import logging
from dataclasses import dataclass
import httpx
from app.core.config import get_settings

logger = logging.getLogger("rideseat.whatsapp")


@dataclass
class WhatsAppDispatchResult:
    delivered: bool
    provider: str
    detail: str


class WhatsAppClient:
    """Dispatches WhatsApp notifications via Twilio or Meta WhatsApp Cloud API."""

    @staticmethod
    async def send_message(*, to_phone: str, body: str) -> WhatsAppDispatchResult:
        settings = get_settings()
        provider = settings.WHATSAPP_PROVIDER.lower()

        if provider == "twilio" and settings.TWILIO_ACCOUNT_SID and settings.TWILIO_AUTH_TOKEN:
            url = (
                f"https://api.twilio.com/2010-04-01/Accounts/"
                f"{settings.TWILIO_ACCOUNT_SID}/Messages.json"
            )
            async with httpx.AsyncClient(timeout=10.0) as client:
                resp = await client.post(
                    url,
                    auth=(settings.TWILIO_ACCOUNT_SID, settings.TWILIO_AUTH_TOKEN),
                    data={
                        "From": f"whatsapp:{settings.TWILIO_WHATSAPP_FROM}",
                        "To": f"whatsapp:{to_phone}",
                        "Body": body,
                    },
                )
            if 200 <= resp.status_code < 300:
                return WhatsAppDispatchResult(True, "twilio", "sent")
            return WhatsAppDispatchResult(
                False, "twilio", f"Twilio error {resp.status_code}: {resp.text}"
            )

        if (
            provider == "meta_cloud"
            and settings.META_WHATSAPP_TOKEN
            and settings.META_WHATSAPP_PHONE_NUMBER_ID
        ):
            url = (
                f"https://graph.facebook.com/v20.0/"
                f"{settings.META_WHATSAPP_PHONE_NUMBER_ID}/messages"
            )
            async with httpx.AsyncClient(timeout=10.0) as client:
                resp = await client.post(
                    url,
                    headers={"Authorization": f"Bearer {settings.META_WHATSAPP_TOKEN}"},
                    json={
                        "messaging_product": "whatsapp",
                        "to": to_phone.lstrip("+"),
                        "type": "text",
                        "text": {"body": body},
                    },
                )
            if 200 <= resp.status_code < 300:
                return WhatsAppDispatchResult(True, "meta_cloud", "sent")
            return WhatsAppDispatchResult(
                False, "meta_cloud", f"Meta API error {resp.status_code}: {resp.text}"
            )

        # Development / unconfigured provider mode: persist locally without claiming external SMS/WhatsApp delivery
        logger.info("WhatsApp alert queued (provider=%s) to=%s body=%s", provider, to_phone, body)
        return WhatsAppDispatchResult(
            False,
            provider,
            "Recorded in notifications (configure WHATSAPP_PROVIDER credentials for external delivery)",
        )
