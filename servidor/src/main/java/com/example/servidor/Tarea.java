package com.example.servidor;

public class Tarea {

    private Long id;
    private String texto;
    private boolean completada;

    public Tarea(Long id, String texto, boolean completada) {
        this.id = id;
        this.texto = texto;
        this.completada = completada;
    }

    public Long getId() {
        return id;
    }

    public String getTexto() {
        return texto;
    }

    public boolean isCompletada() {
        return completada;
    }

    public void setCompletada(boolean completada) {
        this.completada = completada;
    }
}
