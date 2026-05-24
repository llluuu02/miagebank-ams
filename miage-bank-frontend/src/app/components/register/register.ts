import { Component } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { RouterModule, Router } from '@angular/router';
import { ApiService } from '../../services/api';

@Component({
  selector: 'app-register',
  standalone: true,
  imports: [CommonModule, FormsModule, RouterModule],
  templateUrl: './register.html',
  styleUrls: ['./register.css']
})
export class RegisterComponent {
  nouveauClient = { nom: '', prenom: '' };
  messageCreation: string = '';

  constructor(private apiService: ApiService, private router: Router) {}

  creerClient() {
    if (!this.nouveauClient.nom || !this.nouveauClient.prenom) return;

    this.apiService.creerClient(this.nouveauClient).subscribe({
      next: (client) => {
        console.log('Réponse du serveur :', client);
        this.messageCreation = `Succès ! Votre ID de connexion est : ${client.idClient}`;
        this.nouveauClient = { nom: '', prenom: '' };
      },
      error: (err) => {
        this.messageCreation = 'Erreur lors de la création.';
      },
    });
  }
}
