// supabase/functions/enviar-notificacion/index.ts
// Edge Function que envía notificaciones FCM a los admins
// Desplegar con: supabase functions deploy enviar-notificacion

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const FCM_URL = "https://fcm.googleapis.com/v1/projects/acp-bines-498303/messages:send";

serve(async (req) => {
    try {
        const { sector_id, tipo, mensaje, valor_actual, valor_umbral } = await req.json();

        const supabase = createClient(
            Deno.env.get("SUPABASE_URL")!,
            Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
        );

        // Obtener tokens FCM de todos los admins activos
        const { data: admins } = await supabase
            .from("trabajadores")
            .select("fcm_token, nombre")
            .eq("rol", "admin")
            .eq("activo", true)
            .not("fcm_token", "is", null);

        if (!admins || admins.length === 0) {
            return new Response(JSON.stringify({ error: "Sin admins con token FCM" }), { status: 200 });
        }

        // Registrar alerta en la base de datos
        await supabase.from("alertas").insert({
            sector_id,
            tipo,
            mensaje,
            valor_actual,
            valor_umbral,
        });

        // Título según tipo de alerta
        const titulo = tipo === "vacios_escasos"
            ? "⚠️ Stock bajo de bines"
            : "📦 Carga lista para recoger";

        // Enviar notificación a cada admin
        const accessToken = Deno.env.get("FCM_ACCESS_TOKEN")!;
        const envios = admins.map(async (admin: any) => {
            const body = {
                message: {
                    token: admin.fcm_token,
                    notification: {
                        title: titulo,
                        body: mensaje,
                    },
                    android: {
                        priority: "high",
                        notification: {
                            sound: "default",
                            channel_id: "acp_bines_channel",
                        },
                    },
                },
            };

            const res = await fetch(FCM_URL, {
                method: "POST",
                headers: {
                    "Content-Type": "application/json",
                    Authorization: `Bearer ${accessToken}`,
                },
                body: JSON.stringify(body),
            });

            return res.json();
        });

        const resultados = await Promise.all(envios);
        return new Response(JSON.stringify({ ok: true, resultados }), { status: 200 });

    } catch (error) {
        return new Response(JSON.stringify({ error: error.message }), { status: 500 });
    }
});