resource "aws_bedrock_guardrail" "rag-gaurdrail" {
  name                      = "rag-guardrail"
  blocked_input_messaging   = "Sorry, model does not support this input"
  blocked_outputs_messaging = "Sorry, model response is blocked" #Lambda agent is not using output blocking

  content_policy_config {

    filters_config {
      input_enabled   = true
      output_enabled  = false
      input_strength  = "HIGH"
      output_strength = "MEDIUM"
      input_action    = "BLOCK"
      type            = "HATE"
    }
        filters_config {
      input_enabled   = true
      output_enabled  = false
      input_strength  = "HIGH"
      output_strength = "MEDIUM"
      input_action    = "BLOCK"
      type            = "SEXUAL"
    }
        filters_config {
      input_enabled   = true
      output_enabled  = false
      input_strength  = "HIGH"
      output_strength = "MEDIUM"
      input_action    = "BLOCK"
      type            = "INSULTS"
    }
            filters_config {
      input_enabled   = true
      output_enabled  = false
      input_strength  = "HIGH"
      output_strength = "MEDIUM"
      input_action    = "BLOCK"
      type            = "VIOLENCE"
    }
    tier_config {
      tier_name = "CLASSIC"
    }
  }
  sensitive_information_policy_config {

    pii_entities_config {
      type           = "NAME"
      action         = "BLOCK"
      input_enabled  = true
      output_enabled = false
    }
    pii_entities_config {
      type           = "PHONE"
      action         = "BLOCK"
      input_enabled  = true
      output_enabled = false
    }

  }
}