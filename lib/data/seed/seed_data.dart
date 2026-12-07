/// Dữ liệu mẫu được nạp vào CSDL ở lần chạy đầu tiên (để demo).
/// Người dùng có thể xóa hoặc thêm bộ từ/từ vựng của riêng mình.
class SeedWord {
  const SeedWord(this.word, this.phonetic, this.partOfSpeech, this.meaning, this.example);

  final String word;
  final String phonetic;
  final String partOfSpeech;
  final String meaning;
  final String example;
}

class SeedDeck {
  const SeedDeck({
    required this.name,
    required this.description,
    required this.colorIndex,
    required this.language,
    required this.words,
  });

  final String name;
  final String description;
  final int colorIndex;
  final String language;
  final List<SeedWord> words;
}

class SeedData {
  SeedData._();

  static const List<SeedDeck> decks = [
    SeedDeck(
      name: "IELTS cơ bản",
      description: "Từ vựng học thuật thường gặp trong IELTS.",
      colorIndex: 0,
      language: "en-US",
      words: [
        SeedWord("abundant", "/əˈbʌndənt/", "adj", "dồi dào, phong phú", "The region has abundant natural resources."),
        SeedWord("acquire", "/əˈkwaɪər/", "v", "đạt được, tiếp thu", "Children acquire language very quickly."),
        SeedWord("adequate", "/ˈædɪkwət/", "adj", "đầy đủ, thích đáng", "The food supply was not adequate for everyone."),
        SeedWord("analyze", "/ˈænəlaɪz/", "v", "phân tích", "Scientists analyze the data to find patterns."),
        SeedWord("assess", "/əˈses/", "v", "đánh giá", "Teachers assess students through regular tests."),
        SeedWord("beneficial", "/ˌbenɪˈfɪʃl/", "adj", "có lợi", "Regular exercise is beneficial to health."),
        SeedWord("consequence", "/ˈkɒnsɪkwəns/", "n", "hậu quả", "Pollution has serious consequences for wildlife."),
        SeedWord("contribute", "/kənˈtrɪbjuːt/", "v", "đóng góp", "Many factors contribute to climate change."),
        SeedWord("demonstrate", "/ˈdemənstreɪt/", "v", "chứng minh, trình bày", "The study demonstrates a link between sleep and memory."),
        SeedWord("enhance", "/ɪnˈhɑːns/", "v", "nâng cao, cải thiện", "Technology can enhance the learning experience."),
        SeedWord("essential", "/ɪˈsenʃl/", "adj", "thiết yếu", "Water is essential for all living things."),
        SeedWord("evidence", "/ˈevɪdəns/", "n", "bằng chứng", "There is strong evidence that smoking causes cancer."),
        SeedWord("factor", "/ˈfæktər/", "n", "yếu tố", "Cost is an important factor in my decision."),
        SeedWord("significant", "/sɪɡˈnɪfɪkənt/", "adj", "đáng kể, quan trọng", "There has been a significant increase in prices."),
        SeedWord("sustainable", "/səˈsteɪnəbl/", "adj", "bền vững", "We need more sustainable sources of energy."),
        SeedWord("trend", "/trend/", "n", "xu hướng", "There is a growing trend towards working from home."),
        SeedWord("undergo", "/ˌʌndərˈɡəʊ/", "v", "trải qua", "The city is undergoing rapid change."),
        SeedWord("vulnerable", "/ˈvʌlnərəbl/", "adj", "dễ bị tổn thương", "Young children are vulnerable to infection."),
        SeedWord("reduce", "/rɪˈduːs/", "v", "giảm", "Governments should reduce carbon emissions."),
        SeedWord("phenomenon", "/fɪˈnɒmɪnən/", "n", "hiện tượng", "Urbanization is a global phenomenon."),
      ],
    ),
    SeedDeck(
      name: "TOEIC công sở",
      description: "Từ vựng môi trường làm việc và kinh doanh.",
      colorIndex: 1,
      language: "en-US",
      words: [
        SeedWord("agenda", "/əˈdʒendə/", "n", "chương trình họp", "Please check the agenda before the meeting."),
        SeedWord("negotiate", "/nɪˈɡəʊʃieɪt/", "v", "đàm phán", "We need to negotiate the contract terms."),
        SeedWord("invoice", "/ˈɪnvɔɪs/", "n", "hóa đơn", "The invoice must be paid within 30 days."),
        SeedWord("deadline", "/ˈdedlaɪn/", "n", "hạn chót", "The deadline for the report is Friday."),
        SeedWord("colleague", "/ˈkɒliːɡ/", "n", "đồng nghiệp", "I discussed the plan with a colleague."),
        SeedWord("inventory", "/ˈɪnvəntri/", "n", "hàng tồn kho", "The store checks its inventory every week."),
        SeedWord("revenue", "/ˈrevənjuː/", "n", "doanh thu", "The company's revenue grew by ten percent."),
        SeedWord("recruit", "/rɪˈkruːt/", "v", "tuyển dụng", "We plan to recruit five new engineers."),
        SeedWord("schedule", "/ˈʃedjuːl/", "n", "lịch trình", "The schedule has been changed due to the weather."),
        SeedWord("reimburse", "/ˌriːɪmˈbɜːs/", "v", "hoàn tiền", "The company will reimburse your travel expenses."),
        SeedWord("postpone", "/pəʊstˈpəʊn/", "v", "hoãn lại", "They decided to postpone the meeting until Monday."),
        SeedWord("supervisor", "/ˈsuːpəvaɪzər/", "n", "người giám sát", "Please report the problem to your supervisor."),
        SeedWord("warranty", "/ˈwɒrənti/", "n", "bảo hành", "The laptop comes with a two-year warranty."),
        SeedWord("shipment", "/ˈʃɪpmənt/", "n", "lô hàng", "The shipment arrived two days late."),
        SeedWord("budget", "/ˈbʌdʒɪt/", "n", "ngân sách", "We have a limited budget for this project."),
        SeedWord("candidate", "/ˈkændɪdət/", "n", "ứng viên", "The candidate has five years of experience."),
        SeedWord("purchase", "/ˈpɜːtʃəs/", "v", "mua", "Customers can purchase tickets online."),
        SeedWord("submit", "/səbˈmɪt/", "v", "nộp", "Please submit your application by noon."),
        SeedWord("comply", "/kəmˈplaɪ/", "v", "tuân thủ", "All employees must comply with safety rules."),
        SeedWord("attend", "/əˈtend/", "v", "tham dự", "Over two hundred people attended the conference."),
      ],
    ),
    SeedDeck(
      name: "Giao tiếp hằng ngày",
      description: "Từ vựng cho các tình huống giao tiếp thường gặp.",
      colorIndex: 2,
      language: "en-US",
      words: [
        SeedWord("greet", "/ɡriːt/", "v", "chào hỏi", "She greeted the guests at the door."),
        SeedWord("appointment", "/əˈpɔɪntmənt/", "n", "cuộc hẹn", "I have a dentist appointment at three."),
        SeedWord("borrow", "/ˈbɒrəʊ/", "v", "mượn", "Can I borrow your pen for a minute?"),
        SeedWord("recommend", "/ˌrekəˈmend/", "v", "giới thiệu, đề xuất", "Can you recommend a good restaurant nearby?"),
        SeedWord("neighbor", "/ˈneɪbər/", "n", "hàng xóm", "Our neighbor is very friendly."),
        SeedWord("delicious", "/dɪˈlɪʃəs/", "adj", "ngon", "This soup is absolutely delicious."),
        SeedWord("convenient", "/kənˈviːniənt/", "adj", "tiện lợi", "The hotel is in a convenient location."),
        SeedWord("exhausted", "/ɪɡˈzɔːstɪd/", "adj", "kiệt sức", "I was exhausted after the long flight."),
        SeedWord("directions", "/dəˈrekʃnz/", "n", "chỉ đường", "Could you give me directions to the station?"),
        SeedWord("afford", "/əˈfɔːd/", "v", "đủ khả năng chi trả", "I cannot afford a new phone right now."),
        SeedWord("nervous", "/ˈnɜːvəs/", "adj", "lo lắng", "She felt nervous before the interview."),
        SeedWord("suggest", "/səˈdʒest/", "v", "gợi ý", "I suggest we take a taxi."),
        SeedWord("reservation", "/ˌrezəˈveɪʃn/", "n", "đặt chỗ", "I made a reservation for two at eight."),
        SeedWord("traffic", "/ˈtræfɪk/", "n", "giao thông", "The traffic was terrible this morning."),
        SeedWord("forecast", "/ˈfɔːkɑːst/", "n", "dự báo", "The forecast says it will rain tomorrow."),
        SeedWord("apologize", "/əˈpɒlədʒaɪz/", "v", "xin lỗi", "I apologize for being late."),
        SeedWord("available", "/əˈveɪləbl/", "adj", "rảnh, có sẵn", "Are you available this afternoon?"),
        SeedWord("experience", "/ɪkˈspɪəriəns/", "n", "kinh nghiệm, trải nghiệm", "Traveling alone was a great experience."),
        SeedWord("journey", "/ˈdʒɜːni/", "n", "chuyến đi", "The journey to the village takes three hours."),
        SeedWord("hobby", "/ˈhɒbi/", "n", "sở thích", "My hobby is playing the guitar."),
      ],
    ),
  ];
}
