import secrets
from app.core.security import sign_payment_challenge, verify_payment_signature


class PaymentGatewayAdapter:
    """Server-side payment gateway integration & cryptographic verification."""

    @staticmethod
    def create_intent(payment_id: str, provider: str, amount: float) -> tuple[str, str]:
        provider_intent_id = f"pi_{provider}_{secrets.token_hex(12)}"
        challenge = sign_payment_challenge(
            payment_id=payment_id,
            provider_intent_id=provider_intent_id,
            amount=f"{amount:.2f}",
        )
        return provider_intent_id, challenge

    @staticmethod
    def verify_confirmation(
        payment_id: str,
        provider_intent_id: str,
        amount: float,
        verification_token: str,
        signature: str,
    ) -> bool:
        if provider_intent_id != verification_token:
            return False
        return verify_payment_signature(
            payment_id=payment_id,
            provider_intent_id=provider_intent_id,
            amount=f"{amount:.2f}",
            signature=signature,
        )
