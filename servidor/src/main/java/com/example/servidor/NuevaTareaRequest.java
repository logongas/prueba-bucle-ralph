package com.example.servidor;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public class NuevaTareaRequest {

    @NotBlank(message = "El texto no puede estar vacío")
    @Size(max = 255, message = "El texto no puede tener más de 255 caracteres")
    private String texto;

    public String getTexto() {
        return texto;
    }
}
