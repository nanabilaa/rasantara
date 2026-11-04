# Rasantara

**Menjaga Cita Rasa, Menguatkan Rezeki Rakyat.**

Rasantara is a social food journaling application designed to help people document their culinary experiences, discover local food through community recommendations, and support local food businesses.

Through Rasantara, users can keep track of the food they have tried, share their experiences, and explore culinary recommendations from other users.

## About the Project

Rasantara brings together three main concepts:

- **Arsip Rasa** — A personal food journal to document meals, reviews, ratings, photos, and dining experiences.
- **Jelajah Rasa** — A space to discover food and local places through community experiences.
- **Gotong Royong Kuliner** — An initiative to support local food businesses through the planned Melarisi Warung feature.

## Tech Stack

| Technology | Purpose |
|---|---|
| Laravel | Backend and REST API |
| PHP | Backend programming language |
| MySQL | Database management |
| Laravel Sanctum | API authentication |
| Flutter | Mobile application |
| Dart | Mobile application programming language |

## Core Features

- User registration and authentication
- Create, read, update, and delete food journals
- Upload food photos
- Public and private journal visibility
- Home feed
- Search food and local food places
- User profiles and public journals
- Follow and unfollow users

Additional features, including Melarisi Warung, are planned for future development.

## Project Structure

```text
rasantara-api/
├── app/
│   ├── Http/
│   │   └── Controllers/
│   │       └── Api/
│   └── Models/
├── bootstrap/
├── config/
├── database/
│   ├── migrations/
│   └── seeders/
├── routes/
│   └── api.php
├── storage/
├── tests/
├── .env.example
├── artisan
└── composer.json
```

## Getting Started

### Requirements

Make sure the following tools are installed:

- PHP
- Composer
- MySQL
- Git

### Installation

**1. Clone the repository**

```bash
git clone https://github.com/nanabilaa/rasantara.git
```

**2. Navigate to the project directory**

```bash
cd rasantara
```

**3. Install dependencies**

```bash
composer install
```

**4. Create the environment file**

```bash
cp .env.example .env
```

**5. Generate the application key**

```bash
php artisan key:generate
```

**6. Configure the database**

Open `.env` and update the database configuration:

```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=rasantara
DB_USERNAME=root
DB_PASSWORD=
```

Create the `rasantara` database in MySQL before running migrations.

**7. Run database migrations**

```bash
php artisan migrate
```

**8. Start the development server**

```bash
php artisan serve
```

The application will be available at:

```text
http://127.0.0.1:8000
```

## API Development

The backend is designed around RESTful API principles. API routes are organized under the `/api/v1` prefix.

Planned API modules include:

- Authentication
- Food Logs
- Home Feed
- Discover
- User Profiles
- Following System

API documentation and endpoint implementations will be updated as development progresses.

## Development Status

Rasantara is currently under development as part of an academic software engineering project.

Features and API specifications may change as the application evolves.

## Repository

GitHub: https://github.com/nanabilaa/rasantara

---

**Rasantara**  
A place to keep food memories and discover local culinary experiences.
