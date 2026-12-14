
-- Oturum 6 | Ödev: bir hafta önceyle karşılaştırma
-- Çalıştırma, terminalde depo kökünden:
--   bash oturumlar/06/spark.sh -f spark/kopru_haftalik.sql
-- Dosya kendi başına çalışır: ikinci kez çalıştığında aynı tabloyu verir.

-- Adım 1. lake.gold.kopru_haftalik tablosu
CREATE OR REPLACE TABLE lake.gold.kopru_haftalik
USING iceberg
AS
SELECT b.kopru, b.tarih, b.saat, b.ort_arac,
       g.ort_arac AS gecen_hafta,
       round(b.ort_arac - g.ort_arac, 1) AS fark
FROM lake.gold.kopru_saatlik b
JOIN lake.gold.kopru_saatlik g
  ON b.kopru = g.kopru
 AND b.saat = g.saat
 AND g.tarih = date_sub(b.tarih, 7);

-- Adım 2. Bakım ekibinin sorusu: gece 03.00'te trafiği haftadan haftaya en çok oynayan köprü
SELECT kopru, round(avg(abs(fark)), 1) AS ort_oynama
FROM lake.gold.kopru_haftalik
WHERE saat = 3
GROUP BY kopru
ORDER BY ort_oynama DESC;

-- Performans notu. Her sorunun altındaki Cevap satırını doldurun; satırlar -- ile başlar.
-- 1. Spark Adım 1'deki join için hangi stratejiyi seçti? Planın hangi satırında gördünüz, neden bu stratejiyi seçti?
-- Cevap: BroadcastHashJoin seçti. Planda BroadcastHashJoin ve BroadcastExchange satırlarında gördüm.
-- Gold tablosu tek dosya ve yaklaşık 207 KB, Spark'ın 10 MB broadcast sınırının çok altında. Bu yüzden
-- küçük tarafı her işçiye kopyaladı, SortMergeJoin'deki gibi iki tarafı sıralamaya gerek kalmadı.
-- 2. lake.gold.kopru_haftalik kaç dosyadan oluşuyor? Bu tabloya partition ekler miydiniz? Neden?
-- Cevap: 1 dosya, yaklaşık 261 KB. Partition eklemezdim. Tablo zaten küçük (37 bin satır); Uygulama 4'te
-- günlük partition her gün için ayrı dosya üretip yüzlerce küçük dosya yaptı ve sorguyu hızlandırmadı.
-- 3. Adım 2'nin sonucuna göre bakım ekibi geçen haftanın gece trafiğine hangi köprüde en az güvenebilir?
-- Cevap: Yavuz Sultan Selim Köprüsü. Gece 03.00'te ortalama 13,1 araç oynuyor, ikinci sıradaki
-- Haliç'in (7,2) neredeyse iki katı.-
