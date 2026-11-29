package com.example.servidor;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public class NuevaTareaRequest {

    @NotBlank(message = "El texto no puede estar vacío")
    @Size(max = 200, message = "El texto no puede tener más de 200 caracteres")
    private String texto;

    public String getTexto() {
        return texto;
    }
}
