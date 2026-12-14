package com.example.servidor;

public class ResumenTareas {

    private final long total;
    private final long completadas;
    private final long pendientes;

    public ResumenTareas(long total, long completadas, long pendientes) {
        this.total = total;
        this.completadas = completadas;
        this.pendientes = pendientes;
    }

    public long getTotal() {
        return total;
    }

    public long getCompletadas() {
        return completadas;
    }

    public long getPendientes() {
        return pendientes;
    }
}
