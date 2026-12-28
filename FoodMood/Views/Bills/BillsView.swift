import SwiftUI

struct BillsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: FoodMoodStore
    var presentedInSheet: Bool = false
    @State private var showAddBill = false
    @State private var editingBill: BillItem?

    private var durationDays: Int {
        store.activePlan?.input.durationDays ?? 30
    }

    private var totalProrated: Decimal {
        let total = store.bills
            .filter(\.isEnabled)
            .reduce(0.0) { $0 + $1.proratedCost(forDays: durationDays).doubleValue }
        return Decimal(total.rounded())
    }

    var body: some View {
        NavigationStack {
            List {
                // Clean figure header
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(NairaFormat.string(from: totalProrated))
                            .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                        Text("Reserved over \(durationDays) days")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                    .padding(.bottom, 12)
                    .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }

                if store.bills.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Keep fuel, gas, light, and data separate from your grocery cash.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Button("Add a bill") {
                                showAddBill = true
                            }
                            .font(.subheadline.weight(.semibold))
                        }
                        .padding(.vertical, 8)
                        .listRowSeparator(.hidden)
                    }
                } else {
                    Section {
                        ForEach(store.bills) { bill in
                            HStack(spacing: 14) {
                                Button {
                                    store.toggleBillPaid(bill.id)
                                } label: {
                                    CircularCheck(isChecked: bill.isPaid)
                                }
                                .buttonStyle(.plain)
                                .sensoryFeedback(.impact(weight: .light), trigger: bill.isPaid)

                                Button {
                                    editingBill = bill
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(bill.name)
                                                .font(.body)
                                                .strikethrough(bill.isPaid)
                                                .foregroundStyle(bill.isPaid ? .secondary : .primary)
                                            Text("\(NairaFormat.string(from: bill.amountNaira)) · \(bill.frequency.title)")
                                                .font(.footnote)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Text(NairaFormat.string(from: bill.proratedCost(forDays: durationDays)))
                                            .font(.subheadline.weight(.medium).monospacedDigit())
                                            .foregroundStyle(bill.isEnabled ? .primary : .tertiary)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 6)
                            .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    store.deleteBill(bill.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .tint(FoodMoodTheme.shortfallAlert)
                            }
                        }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background(FoodMoodTheme.canvas)
            .navigationTitle("Bills")
            .toolbar {
                if presentedInSheet {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Done") { dismiss() }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddBill = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddBill) {
                BillEditorSheet(existing: nil) { store.addBill($0) }
            }
            .sheet(item: $editingBill) { bill in
                BillEditorSheet(existing: bill) { store.updateBill($0) }
            }
        }
    }
}

struct BillEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let existing: BillItem?
    let onSave: (BillItem) -> Void

    @State private var name = ""
    @State private var category: BillCategory = .fuel
    @State private var amountText = ""
    @State private var frequency: BillFrequency = .weekly
    @State private var isEnabled = true
    @State private var isPaid = false

    private let quickPresets: [(String, BillCategory)] = [
        ("Fuel", .fuel),
        ("Cooking Gas", .cookingGas),
        ("Electricity", .electricity),
        ("Data", .data),
        ("Transport", .transport)
    ]

    var body: some View {
        NavigationStack {
            Form {
                if existing == nil {
                    Section {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickPresets, id: \.0) { preset in
                                    Button {
                                        name = preset.0
                                        category = preset.1
                                    } label: {
                                        Text(preset.0)
                                            .font(.caption.weight(.semibold))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 7)
                                            .background(name == preset.0 ? FoodMoodTheme.ink : FoodMoodTheme.subtleSurface)
                                            .foregroundStyle(name == preset.0 ? FoodMoodTheme.inkOnAccent : .primary)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                Section {
                    TextField("Name (e.g., Fuel)", text: $name)
                    HStack {
                        Text("₦").foregroundStyle(.secondary)
                        TextField("Amount", text: $amountText)
                            .nairaFormatted($amountText)
                    }
                    Picker("Frequency", selection: $frequency) {
                        ForEach(BillFrequency.allCases) { freq in
                            Text(freq.title).tag(freq)
                        }
                    }
                }

                Section {
                    Toggle("Deduct from food budget", isOn: $isEnabled)
                        .tint(FoodMoodTheme.toggleTint)
                    Toggle("Already paid", isOn: $isPaid)
                        .tint(FoodMoodTheme.toggleTint)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(existing == nil ? "Add Bill" : "Edit Bill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let amount = NairaFormat.parse(amountText) ?? 0
                        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        let bill = BillItem(
                            id: existing?.id ?? UUID(),
                            name: cleanName.isEmpty ? category.title : cleanName,
                            category: category,
                            amountNaira: amount,
                            frequency: frequency,
                            isEnabled: isEnabled,
                            isPaid: isPaid
                        )
                        onSave(bill)
                        dismiss()
                    }
                    .disabled((NairaFormat.parse(amountText) ?? 0) <= 0)
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    category = existing.category
                    amountText = NairaFormat.editableString(from: existing.amountNaira)
                    frequency = existing.frequency
                    isEnabled = existing.isEnabled
                    isPaid = existing.isPaid
                } else {
                    name = "Fuel"
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
