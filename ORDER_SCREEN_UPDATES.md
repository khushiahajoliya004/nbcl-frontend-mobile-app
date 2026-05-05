# Order Screen Updates - Mobile App

## Changes Made

### 1. Removed Screens
- ✅ Deleted `order_type_selection_screen.dart`
- ✅ Deleted `create_multiple_orders_screen.dart`

### 2. Updated `create_order_screen.dart`

#### Added Order Type Toggle
- Added radio button toggle at the top: **Single** or **Multiple**
- Design matches the Cash/Credit payment type toggle
- Single: Blue color (primary)
- Multiple: Green color (success)

#### Single Order Mode (Default)
- Works exactly as before
- Shows consignee selector (Self/Consignee dropdown)
- Shows product list with quantities
- Submit creates single order

#### Multiple Order Mode
- Hides search bar and product list
- Shows dynamic delivery list
- Each delivery has:
  - **Delivery Type Toggle**: Consignee or Self
  - **If Consignee**: Dropdown to select consignee
  - **If Self**: Text input for delivery note (e.g., "Warehouse A")
  - **Product Dropdown**: Select one product per delivery
  - **Quantity Input**: With +/- buttons
  - **Total Display**: Shows price × quantity
  - **Delete Button**: Remove delivery
- **Add Delivery Button**: Add more deliveries
- Submit creates ONE sales order with multiple deliveries

### 3. Fixed Dropdown Error
**Problem**: "There should be exactly one item with [DropdownButton]'s value"

**Solution**: 
- Changed `DeliveryItem.selectedProduct` from `OrderItem?` to `String? selectedProductId`
- Dropdown now uses product ID as value instead of OrderItem instances
- This prevents duplicate value errors since each product has a unique ID

### 4. API Integration
- Single order: Uses existing `/sales-orders` endpoint
- Multiple order: Uses `/sales-orders/multiple` endpoint with deliveries array:
  ```json
  {
    "distributorId": "uuid",
    "categoryId": "uuid",
    "deliveries": [
      {
        "consigneeId": "uuid",
        "isSelfDelivery": false,
        "items": [{"productId": "uuid", "quantity": 10}]
      },
      {
        "consigneeId": null,
        "isSelfDelivery": true,
        "selfDeliveryNote": "Warehouse A",
        "items": [{"productId": "uuid", "quantity": 5}]
      }
    ],
    "paymentType": "CASH",
    "dueDate": "2026-03-15T00:00:00.000Z"
  }
  ```

### 5. Bottom Bar Updates
- Dynamically calculates totals based on order type
- For single: Uses OrderProvider totals
- For multiple: Calculates from delivery items
- Shows delivery count for multiple orders

## How to Use

1. **Select Distributor** from distributor list
2. **Choose Order Type**:
   - **Single**: Create order with one delivery point
   - **Multiple**: Create order with multiple delivery points
3. **For Single**:
   - Select Self or Consignee
   - Add products and quantities
   - Submit
4. **For Multiple**:
   - Click "Add Delivery" to add delivery points
   - For each delivery:
     - Choose Consignee or Self
     - Select product
     - Enter quantity
   - Submit (creates ONE order with all deliveries)

## Testing Checklist

- [ ] Single order with self delivery works
- [ ] Single order with consignee works
- [ ] Multiple order with 2 consignees works
- [ ] Multiple order with 2 self deliveries works
- [ ] Multiple order with mix (1 consignee + 1 self) works
- [ ] Product dropdown shows all products
- [ ] Quantity +/- buttons work
- [ ] Total calculation is correct
- [ ] Delete delivery works
- [ ] Add delivery works
- [ ] Submit shows success dialog
- [ ] Order appears in orders list
