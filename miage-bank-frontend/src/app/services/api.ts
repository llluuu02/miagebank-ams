import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';

@Injectable({
  providedIn: 'root'
})
export class ApiService {
  // L'adresse de votre API Gateway
  private baseUrl = '/api';

  constructor(private http: HttpClient) { }

  // --- CLIENTS ---
  // Remplacer par GET /clients si vous avez créé la route
  getClient(id: number): Observable<any> {
    return this.http.get(`${this.baseUrl}/clients/${id}`);
  }

  creerClient(client: any): Observable<any> {
    return this.http.post(`${this.baseUrl}/clients`, client);
  }

  // --- LE COMPOSITE MAGIQUE ---
  getClientComplet(id: number): Observable<any> {
    return this.http.get(`${this.baseUrl}/api-composite/client-complet/${id}`);
  }
}
