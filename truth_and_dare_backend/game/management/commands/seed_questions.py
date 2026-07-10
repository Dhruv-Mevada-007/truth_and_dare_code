from django.core.management.base import BaseCommand

from game.models import Question

TRUTHS = [
    # funny
    ("funny", "What's the most embarrassing autocorrect fail you've sent?", 1),
    ("funny", "What's a weird habit you do when no one's watching?", 1),
    ("funny", "What's the dumbest thing you've cried over?", 1),
    ("funny", "What's the worst pickup line you've ever used or received?", 1),
    ("funny", "What's a lie you told as a kid that you still feel guilty about?", 1),
    ("funny", "What's the weirdest dream you've had about someone in this room?", 2),
    ("funny", "What's your most irrational fear?", 1),
    ("funny", "What's the most ridiculous excuse you've used to skip something?", 1),
    # deep
    ("deep", "What's something you're proud of that you rarely talk about?", 1),
    ("deep", "What's a fear you've never told anyone here?", 2),
    ("deep", "What does your ideal life look like five years from now?", 1),
    ("deep", "What's a moment that changed how you see the world?", 2),
    ("deep", "What's something you wish you could tell your younger self?", 1),
    ("deep", "What's the hardest goodbye you've ever had to say?", 2),
    ("deep", "What's a belief you held strongly but later changed your mind about?", 1),
    ("deep", "What's something you're still healing from?", 2),
    # spicy
    ("spicy", "Who in this room would you swipe right on?", 2),
    ("spicy", "What's the boldest thing you've done for a crush?", 2),
    ("spicy", "Have you ever had a crush on someone in this room?", 2),
    ("spicy", "What's your biggest red flag in relationships?", 2),
    ("spicy", "What's the most attractive trait you look for in someone?", 1),
    ("spicy", "Describe your dream date in one sentence.", 1),
    ("spicy", "What's a flirty text you've sent and instantly regretted?", 2),
    # friendship
    ("friendship", "What's your favorite memory with the people in this room?", 1),
    ("friendship", "Who do you call first when something big happens?", 1),
    ("friendship", "What's one thing you admire about the person to your left?", 1),
    ("friendship", "What's a moment someone here made you laugh until it hurt?", 1),
    ("friendship", "If you had to pick a 'group mom/dad', who would it be and why?", 1),
    ("friendship", "What's a quality you wish more of your friends had?", 1),
    # embarrassing
    ("embarrassing", "What's the most embarrassing thing in your phone gallery right now?", 2),
    ("embarrassing", "What's a time you got caught talking about someone?", 2),
    ("embarrassing", "What's the most embarrassing thing your parents have seen you do?", 2),
    ("embarrassing", "What's a nickname you hope no one in this room knows about?", 1),
    ("embarrassing", "What's the most awkward thing you've done in public?", 1),
    # party
    ("party", "What's the wildest party story you have?", 2),
    ("party", "Who here would you want as your partner in a heist?", 1),
    ("party", "What's a rumor you've heard about yourself?", 2),
    ("party", "What's the last thing you searched on your phone?", 2),
    # couples
    ("couples", "What's the first thing you noticed about your partner?", 1),
    ("couples", "What's a small thing your partner does that makes you smile?", 1),
    ("couples", "What's one thing you'd change about how you two met?", 1),
    ("couples", "What's the most romantic thing you've planned for someone?", 1),
    # random
    ("random", "What's the last thing you Googled?", 1),
    ("random", "If you could swap lives with anyone for a day, who would it be?", 1),
    ("random", "What's a skill you wish you had but never learned?", 1),
    ("random", "What's the most spontaneous thing you've ever done?", 1),
]

DARES = [
    # funny
    ("funny", "Talk in an accent of your choice for the next 3 rounds.", 1),
    ("funny", "Do your best impression of another player in the room.", 1),
    ("funny", "Let the group give you a new nickname for the rest of the game.", 1),
    ("funny", "Speak only in questions for the next 2 minutes.", 1),
    ("funny", "Do 10 seconds of your worst dance move right now.", 1),
    ("funny", "Try to lick your elbow for 15 seconds.", 1),
    ("funny", "Make up a 15-second jingle about the person to your right.", 1),
    # deep
    ("deep", "Share one thing you're grateful for about the person to your right.", 1),
    ("deep", "Tell the group one goal you're chasing this year.", 1),
    ("deep", "Give an honest compliment to everyone in the room.", 1),
    ("deep", "Share a moment you felt truly proud of yourself.", 1),
    # spicy
    ("spicy", "Send a flirty text to the 5th contact in your phone (show the group first).", 3),
    ("spicy", "Let the group pick your next dating app bio line.", 2),
    ("spicy", "Hold eye contact with the person across from you for 30 seconds, no laughing.", 2),
    ("spicy", "Give a compliment to someone here that's just a little flirty.", 2),
    # friendship
    ("friendship", "Give a genuine compliment to every player in the circle.", 1),
    ("friendship", "Recreate your first memory with the group, acting it out.", 1),
    ("friendship", "Let another player post anything (text only) on your social media.", 2),
    ("friendship", "Swap an item of clothing with the player next to you for 3 rounds.", 1),
    # embarrassing
    ("embarrassing", "Show the group your most recent text message thread.", 2),
    ("embarrassing", "Read your last 3 sent texts out loud.", 2),
    ("embarrassing", "Let the group scroll your camera roll for 10 seconds.", 2),
    ("embarrassing", "Do your most embarrassing childhood talent right now.", 1),
    # party
    ("party", "Take a silly selfie with everyone in the room and don't delete it for a week.", 1),
    ("party", "Let the group style your hair however they want for 5 minutes.", 1),
    ("party", "Do an impression of the host (or organizer) of tonight.", 1),
    ("party", "Freestyle rap for 15 seconds about this party.", 1),
    # couples
    ("couples", "Recreate your first date in 30 seconds, acting both parts.", 1),
    ("couples", "Write a one-line love note and read it out loud.", 1),
    ("couples", "Give your partner a piggyback ride around the room.", 1),
    # random
    ("random", "Talk like a news anchor for the next round.", 1),
    ("random", "Let the group choose your phone wallpaper for the next 24 hours.", 1),
    ("random", "Do your best 10-second stand-up comedy bit.", 1),
    ("random", "Balance a spoon on your nose for 15 seconds.", 1),
]


class Command(BaseCommand):
    help = "Seeds the database with a categorized bank of Truth and Dare questions."

    def add_arguments(self, parser):
        parser.add_argument(
            "--flush",
            action="store_true",
            help="Delete all existing questions before seeding.",
        )

    def handle(self, *args, **options):
        if options["flush"]:
            deleted, _ = Question.objects.all().delete()
            self.stdout.write(self.style.WARNING(f"Deleted {deleted} existing questions."))

        created_count = 0
        for category, text, intensity in TRUTHS:
            _, created = Question.objects.get_or_create(
                type="truth", category=category, text=text, defaults={"intensity": intensity}
            )
            created_count += int(created)

        for category, text, intensity in DARES:
            _, created = Question.objects.get_or_create(
                type="dare", category=category, text=text, defaults={"intensity": intensity}
            )
            created_count += int(created)

        self.stdout.write(
            self.style.SUCCESS(f"Seed complete. {created_count} new questions added.")
        )
