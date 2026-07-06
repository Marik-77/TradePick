//
//  UserSession.swift
//  TradePick
//
//  Created by Mark Volkov on 03.07.2026.
//

import Foundation

struct UserSession: Codable, Equatable {
    let uid: String
    let email: String?
    let displayName: String?
}
