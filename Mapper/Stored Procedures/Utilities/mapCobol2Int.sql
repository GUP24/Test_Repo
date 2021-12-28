-- DROP FUNCTION [dbo].[mapCobol2Int]

CREATE FUNCTION [dbo].[mapCobol2Int]
(
@Item VARCHAR(20)
)

RETURNS BIGINT

AS
BEGIN
	RETURN 
		(CAST(
			CASE
				WHEN RIGHT(@Item, 1) IN ('[','}','J','K','L','M','N','O','P','Q','R',']')
					THEN '-' + LEFT(@Item, LEN(@Item) - 1) + CHAR(47 + CHARINDEX(RIGHT(@Item, 1), '}JKLMNOPQR0123456789}jklmnopqr') % 11)
				WHEN RIGHT(@Item, 1) IN ('[','{','A','B','C','D','E','F','G','H','I',']')
					THEN LEFT(@Item, LEN(@Item) - 1) + CHAR(47 + CHARINDEX(RIGHT(@Item, 1), '{ABCDEFGHI0123456789{abcdefghi') % 11)
				ELSE @Item
			END  
		AS BIGINT) )
END

go
dba.stagetodbo
go
