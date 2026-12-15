# Journal de bord – 14 décembre 2026

**Projet :** Projet interdisciplinaire BAC2 – 2026-2027  
**Périmètre personnel :** Réseau – switch Alcatel-Lucent, VLAN et topologie  
**Équipement réseau :** Switch Alcatel-Lucent OmniSwitch (modèle et version AOS à confirmer)

## 1. Objectif de la journée

La journée a été consacrée à la préparation de l’infrastructure réseau du projet, à la définition de la segmentation du réseau au moyen de VLAN et à la mise à jour du schéma de topologie.

L’objectif est de disposer d’une infrastructure claire, segmentée et documentée, permettant aux serveurs, aux postes clients et aux visiteurs d’accéder uniquement aux ressources qui leur sont nécessaires, tout en assurant une sortie vers Internet.

## 2. Travail réalisé – Partie switch

### 2.1 Analyse du rôle du switch

Le matériel utilisé est un switch Alcatel-Lucent. La configuration doit donc respecter la syntaxe du système AOS des switches OmniSwitch, qui diffère de la syntaxe Cisco.

La logique retenue est la suivante :
- le switch assure la connexion des équipements au réseau ;
- les ports d’accès sont affectés aux VLAN correspondant aux équipements connectés ;
- les VLAN permettent de séparer logiquement les serveurs, les postes de travail, les équipements et les visiteurs ;
- le switch assure le routage inter-VLAN lorsqu’il est utilisé en couche 3 ;
- le serveur Linux assure désormais la fonction de pare-feu et la sortie vers Internet.

### 2.2 Segmentation du réseau

Le plan de VLAN travaillé pour le projet est le suivant :

| VLAN | Nom | Réseau prévu | Utilisation |
|---:|---|---|---|
| 10 | SERVEURS-WIN | 192.168.10.0/24 | Windows Server : Active Directory, DNS, DHCP et services de fichiers |
| 20 | SERVEURS-LINUX | 192.168.20.0/24 | Serveur Linux : application web et fonctions de sécurité/pare-feu selon l’architecture retenue |
| 30 | POSTES-ATELIER | 192.168.30.0/24 | Postes de préparation et poste partagé de l’atelier |
| 40 | EQUIPEMENTS | 192.168.40.0/24 | Équipements de fabrication et suivi du parc |
| 50 | VISITEURS | 192.168.50.0/24 | Accès séparé pour les visiteurs |
| 99 | MGMT | 192.168.99.0/24 | Administration du switch et des équipements réseau |

Ce plan constitue le plan de travail repris dans les échanges. Les adresses définitives et les passerelles doivent être confirmées avec la configuration réellement présente sur le switch et les serveurs.

### 2.3 Affectation des ports et configuration

La configuration envisagée sur l’OmniSwitch comprend :
- la création des VLAN 10, 20, 30, 40, 50 et 99 ;
- l’affectation des ports physiques aux VLAN correspondants en mode non tagué pour les ports d’accès ;
- l’utilisation de VLAN tagués sur les liens qui doivent transporter plusieurs VLAN ;
- la création des interfaces IP des VLAN si le routage inter-VLAN est activé sur le switch ;
- la configuration du relais DHCP sur les VLAN clients concernés, afin de transmettre les demandes vers le serveur DHCP Windows.

La deuxième étape de travail, portant sur la mise en place des VLAN et l’adaptation de la configuration réseau, a été déclarée terminée. Les sorties de commandes et la configuration effective devront être conservées comme preuves dans le dossier technique.

### 2.4 Routage et sortie Internet

L’architecture a été revue au cours de la journée : **la sortie Internet passe désormais par le serveur Linux, qui assure également la fonction de pare-feu.**

En conséquence :
- le FortiGate a été retiré du schéma de topologie ;
- le serveur Linux est représenté comme l’équipement chargé de contrôler les flux entre le réseau interne et Internet ;
- le switch Alcatel-Lucent reste au centre du réseau local et assure la distribution des VLAN ;
- le routage inter-VLAN est prévu sur le switch, sous réserve de confirmation de la configuration effective ;
- la route par défaut du réseau devra diriger le trafic destiné à Internet vers le serveur Linux, selon le raccordement et le plan IP finalement retenus.

Cette modification doit être prise en compte dans le schéma, dans le plan d’adressage et dans la documentation des principaux flux. Les règles de pare-feu Linux devront notamment empêcher les visiteurs d’accéder librement aux VLAN internes.

## 3. Travail réalisé – Schéma de topologie

Le schéma de l’infrastructure a été préparé puis adapté pour refléter l’architecture retenue.

Les éléments à faire apparaître sont :
- l’accès Internet ;
- le serveur Linux, chargé du pare-feu et de la sortie Internet ;
- le switch Alcatel-Lucent ;
- les six VLAN du projet ;
- le serveur Windows dans le VLAN des serveurs Windows ;
- les postes de l’atelier ;
- les équipements de fabrication ;
- le réseau visiteurs ;
- le VLAN d’administration.

Le FortiGate ne doit plus apparaître dans la version actuelle du schéma, puisqu’il ne fait plus partie de l’architecture retenue.

## 4. Principaux flux réseau à documenter

| Source | Destination | Fonction |
|---|---|---|
| VLAN 30 et VLAN 40 | Serveur Windows – VLAN 10 | Services nécessaires, notamment DNS, authentification et DHCP via relais si nécessaire |
| VLAN 30 | Serveur Linux – VLAN 20 | Accès à l’application intranet, selon les services prévus |
| VLAN 50 | Serveur Linux / Internet | Accès limité aux services autorisés pour les visiteurs et à Internet |
| VLAN 40 | Serveur de suivi du parc | Communication nécessaire au suivi des équipements, à confirmer avec le groupe |
| VLAN 99 | Équipements administrés | Administration réservée aux personnes autorisées |
| VLAN internes autorisés | Serveur Linux puis Internet | Sortie Internet contrôlée par le pare-feu Linux |

Les flux exacts, les ports TCP/UDP nécessaires et les règles de filtrage restent à préciser en fonction des services réellement déployés.

## 5. Vérifications et éléments à conserver

Pour documenter la configuration réelle du switch, les commandes de vérification suivantes sont à exécuter et leurs résultats à conserver :

```text
show vlan
show vlan members
show ip interface
show interfaces
show configuration snapshot
```

Après validation de la configuration, sauvegarder celle-ci selon la version AOS du switch. Les commandes de sauvegarde peuvent varier selon la version ; vérifier la commande adaptée avant de l’exécuter.

Les tests à effectuer lorsque les équipements et les serveurs seront prêts :
- vérifier que chaque équipement reçoit une adresse appartenant au bon VLAN ;
- vérifier la communication avec les passerelles des VLAN ;
- vérifier l’accès aux services Windows et Linux autorisés ;
- vérifier que les visiteurs ne peuvent pas accéder aux réseaux internes non autorisés ;
- vérifier que la sortie Internet passe bien par le serveur Linux ;
- vérifier que les règles du pare-feu Linux bloquent les communications non autorisées.

## 6. Difficultés et points d’attention

- La syntaxe de configuration dépend du modèle exact de l’OmniSwitch et de sa version AOS.
- Les numéros de ports physiques réellement utilisés doivent être relevés et ajoutés au schéma et à la documentation.
- Le plan IP et les passerelles doivent être cohérents entre le switch, Windows Server et Linux.
- Le relais DHCP ne fonctionnera correctement que si le serveur DHCP, le routage et les éventuelles règles de pare-feu autorisent les échanges nécessaires.
- Le serveur Linux étant désormais le point de passage vers Internet et le pare-feu, son raccordement réseau et ses règles de filtrage sont essentiels.
- Il faut distinguer la configuration prévue de la configuration effectivement appliquée et testée.

## 7. Suite du travail

1. Relever le modèle exact du switch et sa version AOS.
2. Exporter ou copier la configuration réelle du switch dans le dépôt Git obligatoire du projet.
3. Vérifier les VLAN, leurs membres, les interfaces IP et les ports utilisés.
4. Confirmer avec le groupe les adresses définitives des serveurs Windows et Linux ainsi que les passerelles.
5. Finaliser le raccordement entre le switch et le serveur Linux pour la sortie Internet.
6. Tester le routage, le DHCP, l’accès aux services et l’isolation du VLAN visiteurs.
7. Mettre à jour le schéma détaillé avec les adresses, les ports et les principaux flux.
8. Conserver les résultats des tests pour le dossier de projet et l’évaluation de l’infrastructure.

## 8. Lien avec les consignes du projet

Le travail effectué contribue au livrable demandé pour le vendredi 18 décembre : **un schéma détaillé du réseau comprenant le plan d’adressage et les principaux flux**.

La configuration du switch et les informations utiles devront également être documentées dans le dossier technique. Le projet impose l’utilisation de Git : la configuration et les documents doivent donc être déposés et régulièrement mis à jour dans le dépôt du groupe.

Chaque configuration réalisée avec l’aide d’une IA doit être comprise, vérifiée et pouvoir être expliquée lors des évaluations. L’historique des prompts et des réponses utilisés doit être conservé individuellement.

---

**Bilan de la journée :** le travail a permis de structurer la partie réseau autour du switch Alcatel-Lucent et des VLAN prévus, puis de mettre à jour l’architecture afin que le serveur Linux assure le rôle de pare-feu et de sortie Internet. La prochaine étape consiste à vérifier la configuration réelle sur le matériel, à confirmer les adresses et les ports, puis à effectuer les tests de connectivité et de filtrage.
