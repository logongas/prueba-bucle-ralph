import { Component, OnInit, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';

@Component({
  selector: 'app-root',
  imports: [],
  templateUrl: './app.component.html',
  styleUrl: './app.component.css'
})
export class AppComponent implements OnInit {
  estadoServidor = '';
  private http = inject(HttpClient);

  ngOnInit() {
    this.http.get('http://localhost:8080/health', { responseType: 'text' }).subscribe(r => {
      this.estadoServidor = r;
    });
  }
}
