# Journal de bord – 17 décembre 2026

**Projet :** Projet interdisciplinaire BAC2 – 2026-2027  
**Périmètre personnel :** Réseau – switch Alcatel-Lucent, VLAN et topologie  
**Équipement réseau :** Switch Alcatel-Lucent OmniSwitch (AOS 6)

## 1. Objectif de la journée

La journée a été consacrée à l'accès du VLAN 50 (visiteurs) à l'extranet, aux ports visiteurs et à la mise à jour de la documentation.

## 2. Travail réalisé – Partie switch

### 2.1 Isolation du VLAN 50

Le VLAN 50 (192.168.50.0/24) était volontairement isolé du reste du réseau par l'ACL `ISOLER_VISITEURS`. Le routage inter-VLAN n'était pas activé auparavant.

### 2.2 Exception pour l'extranet

L'extranet est désormais publié sur le port 443 (le port 8443 n'existe plus). Une exception a donc été demandée :

| Source | Destination | Protocole / port | Décision |
|---|---|---|---|
| VLAN 50 | 192.168.20.10 (serveur Linux) | TCP 443 uniquement | Autorisé |
| VLAN 50 | Autres réseaux internes | Tous | Bloqué |

### 2.3 Diagnostic

- La règle `ISOLER_VISITEURS` a été désactivée pour tester : l'accès a fonctionné, ce qui confirme que l'ACL bloquait le flux.
- Les politiques TCP mises en place sur le switch ont été supprimées : elles n'étaient pas la cause du problème.
- Résultat final : l'accès du VLAN 50 à `https://extranet.projet.lan` fonctionne avec le blocage actif.

### 2.4 Ports visiteurs

D'après la capture `boot.cfg` du 17/12/2026 :
- Ports 1/9 à 1/20 : VLAN 50 (visiteurs). Le port 1/10 est encore en admin down.
- Ports 1/21 à 1/46 : désactivés.

## 3. Travail réalisé – Documentation

La documentation a été mise à jour dans le dossier `Documentation_Switch_OS640-P48L` :
- `Justification.md`
- `01_Infrastructure`
- `FichierBoot` (`boot.cfg` et `boot_sauvegarde.txt`)
- `02_VLAN_Ports`, `03_Reseau`, `04_Security`, `05_Logs`, `06_Configuration` (fichiers `.txt`)

La mise à jour du dépôt GitHub reste à effectuer.

## 4. Tests effectués

| Test | Résultat |
|---|---|
| Accès VLAN 50 → `https://extranet.projet.lan` avec ACL active | OK |
| Accès VLAN 50 → autres réseaux internes | Bloqué |
| Accès à l'extranet depuis l'extérieur de l'entreprise (collègue) | Échec |

## 5. Difficultés et points d'attention

- L'accès externe à l'extranet échoue. Le switch n'est pas en cause : la piste est à chercher côté serveur Linux (pare-feu, redirection de port) ou côté réseau externe.
- Le port 1/10 doit être activé pour être utilisable par les visiteurs.

## 6. Suite du travail

1. Activer le port 1/10 et ajouter d'autres ports visiteurs si nécessaire.
2. Mettre à jour la documentation et le dépôt GitHub.
3. Intégrer l'exception TCP 443 dans le schéma des flux.
4. Préparer la présentation du vendredi 18 décembre.

## 7. Lien avec les consignes du projet

Le travail contribue au livrable du vendredi 18 décembre : un schéma détaillé du réseau avec plan d'adressage et principaux flux. Chaque configuration réalisée avec l'aide d'une IA doit être comprise, vérifiée et pouvoir être expliquée lors des évaluations.

---

**Bilan de la journée :** l'isolation des visiteurs est maintenue avec une seule exception ciblée (TCP 443 vers le serveur Linux) et l'accès à l'extranet fonctionne depuis le VLAN 50. L'accès depuis l'extérieur reste à diagnostiquer.
