# frozen_string_literal: true
# 우아가로수길: 나무 종류 × 지역 목록 페이지
require_relative 'cat_pages'

module WooaCatSite
  # 분류 => [slug, 표시명, 수종 판별식]
  KINDS = {
    '가로수길' => ['all', '가로수길', //],
    '벚꽃' => ['cherry', '벚꽃길', /벚/],
    '이팝' => ['ipop', '이팝나무길', /이팝/],
    '은행' => ['ginkgo', '은행나무길', /은행/],
    '느티' => ['zelkova', '느티나무길', /느티/],
    '단풍' => ['maple', '단풍길', /단풍|복자기/],
    '메타' => ['metasequoia', '메타세쿼이아길', /메타/],
    '배롱' => ['crapemyrtle', '배롱나무길(목백일홍)', /배롱|백일홍/],
    '소나무' => ['pine', '소나무길', /소나무|해송|곰솔|반송/],
    '회화' => ['pagoda', '회화나무길', /회화/],
    '무궁화' => ['mugunghwa', '무궁화길', /무궁화/],
    '산수유' => ['cornus', '산수유길', /산수유/],
    '목련' => ['magnolia', '목련길', /목련/],
    '버즘' => ['planetree', '플라타너스길', /버즘|플라타|양버즘/]
  }.freeze

  class Generator < Jekyll::Generator
    safe true
    priority :low

    def generate(site)
      path = File.join(site.source, '_rawdata/garo.json')
      return unless File.exist?(path)

      rows = JSON.parse(File.read(path, encoding: 'utf-8')).reject { |r| r['slug'].to_s.empty? }
      rows = rows.uniq { |r| r.values_at('garoName', 'sigungu', 'roadSection', 'species', 'roadNm') }
      items = rows.map do |r|
        species = r['species'].to_s
        extra = []
        extra << species unless species.empty?
        extra << "#{WooaHub.comma(r['treeCount'].to_i)}그루" if r['treeCount'].to_i.positive?
        extra << "길이 #{r['length']}km" if r['length'].to_f.positive? && r['length'].to_f <= 200
        { name: r['garoName'], url: "/garo/#{r['slug']}/", cats: KINDS.filter_map { |c, (_, _, rx)| c if species =~ rx },
          sido: r['doShort'], city: r['sigungu'].to_s, dong: '', addr: [r['roadNm'], r['roadSection']].reject { |v| v.to_s.empty? }.join(' · '),
          phone: r['tel'].to_s, sub: '', extra: extra.join(' · '), trees: r['treeCount'].to_i, length: r['length'].to_f, year: r['plantYear'].to_i }
      end

      builder = WooaCat::Builder.new(site, items, conf)
      n = builder.build
      site.pages.each do |page|
        sido = page.data['do_name']
        next unless sido && page.data['layout'] == 'region'

        page.data['catLinks'] = builder.links_for(sido)
      end
      Jekyll.logger.info 'CatGenerator:', "나무×지역 페이지 #{n}개"
    end

    private

    def conf
      {
        slugs: KINDS.to_h { |c, v| [c, v[0]] },
        labels: KINDS.to_h { |c, v| [c, v[1]] },
        title_tail: '위치·길이·수종',
        index_title: '나무별 가로수길 찾기',
        index_lead: '벚꽃길, 단풍길, 메타세쿼이아길처럼 나무 종류를 고르면 지역별 가로수길의 위치와 길이를 볼 수 있습니다.',
        source: '전국가로수길정보표준데이터 기준입니다. 개화·단풍 시기는 해마다 다르며, 나무 수와 길이는 조사 시점 값입니다.',
        stats: method(:stats),
        faq: [
          ['꽃이나 단풍은 언제 보기 좋나요?', '나무 종류와 지역, 그해 날씨에 따라 다릅니다. 방문 전에 최근 개화·단풍 소식을 확인하세요.'],
          ['가로수길을 걸을 때 주의할 점은?', '차도 옆 구간이 많습니다. 사진을 찍을 때 차도에 내려서지 마세요.']
        ]
      }
    end

    def stats(list, _cat)
      lines = []
      longest = list.select { |i| i[:length].positive? && i[:length] <= 200 }.max_by { |i| i[:length] }
      lines << "가장 긴 길: #{longest[:name]} (#{longest[:length]}km)" if longest
      most = list.max_by { |i| i[:trees] }
      lines << "나무가 가장 많은 길: #{most[:name]} (#{WooaHub.comma(most[:trees])}그루)" if most && most[:trees].positive?
      total = list.sum { |i| i[:trees] }
      lines << "등록된 나무 수 합계: #{WooaHub.comma(total)}그루" if total.positive? && list.size > 1
      old = list.select { |i| i[:year] > 1900 }.min_by { |i| i[:year] }
      lines << "가장 오래전에 심은 길: #{old[:name]} (#{old[:year]}년)" if old
      return '' if lines.empty?

      %(<ul class="hub-facts">#{lines.map { |l| "<li>#{WooaHub.h(l)}</li>" }.join}</ul>)
    end
  end
end
