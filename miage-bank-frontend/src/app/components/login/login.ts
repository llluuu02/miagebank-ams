import { Component } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { RouterModule, Router } from '@angular/router'; // Pour naviguer
import { ApiService } from '../../services/api';

@Component({
  selector: 'app-login',
  standalone: true,
  imports: [CommonModule, FormsModule, RouterModule], // RouterModule est essentiel pour les liens
  templateUrl: './login.html',
  styleUrls: ['./login.css']
})
export class LoginComponent {
  loginId: number | null = null;
  messageErreur: string = '';

  constructor(private apiService: ApiService, private router: Router) {}

  seConnecter() {
    if (!this.loginId) return;

    this.apiService.getClient(this.loginId).subscribe({
      next: (client) => {
        this.router.navigate(['/dashboard', this.loginId]);
      },
      error: (err) => {
        this.messageErreur = "Identifiant introuvable.";
      }
    });
  }
}
