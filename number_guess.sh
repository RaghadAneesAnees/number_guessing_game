
#!/bin/bash

PSQL="psql --username=freecodecamp --dbname=number_guess -t --no-align -c"

# Generate a random number between 1 and 1000
SECRET_NUMBER=$(( RANDOM % 1000 + 1 ))

# Ask for the username
echo "Enter your username:"
read -r USERNAME

# Validate username
while [[ -z $USERNAME || ${#USERNAME} -gt 22 ]]
do
  if [[ -z $USERNAME ]]
  then
    echo "Username cannot be empty. Enter your username:"
  else
    echo "Username must be 22 characters or less. Enter your username:"
  fi

  read -r USERNAME
done

# Escape single quotes in the username for SQL
USERNAME_SQL=$(printf "%s" "$USERNAME" | sed "s/'/''/g")

# Check if the user exists
USER_DATA=$($PSQL "SELECT games_played, best_game FROM users WHERE username='$USERNAME_SQL'")

if [[ -z $USER_DATA ]]
then
  echo "Welcome, $USERNAME! It looks like this is your first time here."
  $PSQL "INSERT INTO users(username) VALUES('$USERNAME_SQL')" > /dev/null
else
  IFS='|' read -r GAMES_PLAYED BEST_GAME <<< "$USER_DATA"
  echo "Welcome back, $USERNAME! You have played $GAMES_PLAYED games, and your best game took $BEST_GAME guesses."
fi

# Start the guessing game
echo "Guess the secret number between 1 and 1000:"
read -r GUESS

NUMBER_OF_GUESSES=1

while true
do
  if [[ ! $GUESS =~ ^-?[0-9]+$ ]]
  then
    echo "That is not an integer, guess again:"
  else
    if [[ $GUESS == -* ]]
    then
      GUESS_NUMBER=$((-10#${GUESS#-}))
    else
      GUESS_NUMBER=$((10#$GUESS))
    fi

    if (( GUESS_NUMBER == SECRET_NUMBER ))
    then
      break
    elif (( GUESS_NUMBER > SECRET_NUMBER ))
    then
      echo "It's lower than that, guess again:"
    else
      echo "It's higher than that, guess again:"
    fi
  fi

  read -r GUESS
  (( NUMBER_OF_GUESSES++ ))
done

# Display the winning message
echo "You guessed it in $NUMBER_OF_GUESSES tries. The secret number was $SECRET_NUMBER. Nice job!"

# Update the user's game statistics
$PSQL "UPDATE users SET games_played = games_played + 1 WHERE username='$USERNAME_SQL'" > /dev/null

# Update best game if this is the user's first game or a better result
$PSQL "UPDATE users SET best_game = $NUMBER_OF_GUESSES WHERE username='$USERNAME_SQL' AND (best_game IS NULL OR best_game > $NUMBER_OF_GUESSES)" > /dev/null
