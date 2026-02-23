import json
import os
from dotenv import load_dotenv

load_dotenv()
import time
import random
import uuid
from datetime import datetime, timedelta
from faker import Faker
from google.cloud import pubsub_v1

# Configuration
PROJECT_ID = os.getenv("PROJECT_ID")
TOPIC_ID = os.getenv("TOPIC_ID")

fake = Faker()
publisher = pubsub_v1.PublisherClient()
topic_path = publisher.topic_path(PROJECT_ID, TOPIC_ID)

# ATIDA CATALOG CONFIGURATION
CATEGORIES = {
    'Visage': ['La Roche-Posay', 'Vichy', 'Avène', 'Caudalie'],
    'Corps et Bain': ['Bioderma', 'Nuxe', 'Uriage'],
    'Compléments Alimentaires': ['Arkopharma', 'NHCO', 'Pileje'],
    'Bébé & Maman': ['Mustela', 'Gallia', 'Pampers'],
    'Solaire': ['Isdin', 'SVR', 'Anthélios']
}

PRODUCT_CATALOG = []
for i in range(50):
    cat = random.choice(list(CATEGORIES.keys()))
    brand = random.choice(CATEGORIES[cat])
    PRODUCT_CATALOG.append({
        "product_id": f"PRD-{1000 + i}",
        "category": cat,
        "brand": brand,
        "price": round(random.uniform(8.5, 65.0), 2)
    })

# DYNAMIC CUSTOMER LOGIC
CUSTOMER_POOL = []

def get_or_create_customer_pool(current_date):
    """ Adds 50 new customers per month to create cohorts. """
    months_passed = (current_date.year - 2025) * 12 + (current_date.month - 12)
    target_size = 100 + (max(0, months_passed) * 50)
    
    while len(CUSTOMER_POOL) < target_size:
        new_id_num = 2000 + len(CUSTOMER_POOL)
        CUSTOMER_POOL.append({
            "customer_id": f"CUST-{new_id_num}",
            "country": random.choice(['France', 'Belgique', 'Espagne']),
            "signup_date": current_date.replace(day=1, hour=10, minute=0, second=0).isoformat()
        })
    return CUSTOMER_POOL

def generate_sales_event(event_date):
    pool = get_or_create_customer_pool(event_date)
    customer = random.choice(pool)
    
    order_id = str(uuid.uuid4())[:8]
    items_count = random.randint(1, 3)
    items = random.sample(PRODUCT_CATALOG, items_count)
    
    order_items = []
    total_amount = 0
    for p in items:
        qty = random.randint(1, 2)
        total_amount += p['price'] * qty
        order_items.append({
            "product_id": p['product_id'],
            "category": p['category'],
            "brand": p['brand'],
            "quantity": qty,
            "price": p['price']
        })

    return {
        "order": {
            "order_id": order_id,
            "customer_id": customer['customer_id'],
            "order_date": event_date.isoformat(),
            "total_amount": round(total_amount, 2),
            "status": "completed",
            "payment_type": random.choice(['credit_card', 'paypal'])
        },
        "customer": customer,
        "items": order_items
    }


current_simulated_date = datetime(2025, 12, 1, 8, 0, 0)
# END DATE: February 23, 2026
end_date = datetime(2026, 2, 23, 23, 59, 59)

print(f"🚀 Historical simulation started...")
print(f"📅 From {current_simulated_date.strftime('%Y-%m-%d')} to {end_date.strftime('%Y-%m-%d')}")

try:
    # CONDITION: Continue until the end date is reached
    while current_simulated_date <= end_date:
        
        data = generate_sales_event(current_simulated_date)
        
        # Send to Pub/Sub
        message_json = json.dumps(data).encode("utf-8")
        publisher.publish(topic_path, message_json)
        
        if current_simulated_date.hour == 0:
            print(f"✅ Simulation in progress: {current_simulated_date.strftime('%Y-%m-%d')} | Customers: {len(CUSTOMER_POOL)}")
        
        # ADVANCE TIME: 1 hour per iteration
        current_simulated_date += timedelta(hours=1)
        

        time.sleep(0.1) 

    print(f"End of simulation. End date {end_date.strftime('%Y-%m-%d')} reached.")

except KeyboardInterrupt:
    print("Simulation stopped by the user.")