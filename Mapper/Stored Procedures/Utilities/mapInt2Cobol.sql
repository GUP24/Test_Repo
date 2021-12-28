-- DROP FUNCTION [dbo].[mapInt2Cobol]

CREATE FUNCTION [dbo].[mapInt2Cobol]
(
	@Item BIGINT
)

RETURNS varchar(20)
AS
BEGIN

DECLARE @varCobol as varchar(20)

SET		@varCobol = ABS(@Item)

IF (@Item < 0)
	BEGIN
		SELECT @varCobol =	LEFT(@varCobol,len(@varCobol)-1)
							+	CASE 
									WHEN RIGHT(@varCobol,1) = '0' THEN '}'
									WHEN RIGHT(@varCobol,1) = '1' THEN 'J'
									WHEN RIGHT(@varCobol,1) = '2' THEN 'K'
									WHEN RIGHT(@varCobol,1) = '3' THEN 'L'
									WHEN RIGHT(@varCobol,1) = '4' THEN 'M'
									WHEN RIGHT(@varCobol,1) = '5' THEN 'N'
									WHEN RIGHT(@varCobol,1) = '6' THEN 'O'
									WHEN RIGHT(@varCobol,1) = '7' THEN 'P'
									WHEN RIGHT(@varCobol,1) = '8' THEN 'Q'
									WHEN RIGHT(@varCobol,1) = '9' THEN 'R'
								END		
	END
ELSE
	BEGIN
		SELECT @varCobol =	LEFT(@varCobol,len(@varCobol)-1)
							+	CASE 
									WHEN RIGHT(@varCobol,1) = '0' THEN '{'
									WHEN RIGHT(@varCobol,1) = '1' THEN 'A'
									WHEN RIGHT(@varCobol,1) = '2' THEN 'B'
									WHEN RIGHT(@varCobol,1) = '3' THEN 'C'
									WHEN RIGHT(@varCobol,1) = '4' THEN 'D'
									WHEN RIGHT(@varCobol,1) = '5' THEN 'E'
									WHEN RIGHT(@varCobol,1) = '6' THEN 'F'
									WHEN RIGHT(@varCobol,1) = '7' THEN 'G'
									WHEN RIGHT(@varCobol,1) = '8' THEN 'H'
									WHEN RIGHT(@varCobol,1) = '9' THEN 'I'
								END
	END

RETURN
(
	@varCobol
)

END

go
dba.stagetodbo
go
