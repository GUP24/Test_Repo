if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[mapAryValue]') and xtype in (N'FN', N'IF', N'TF'))
drop function [dbo].[mapAryValue]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS OFF 
GO


/****** Object:  User Defined Function dbo.mapMax3Date    Script Date: 2003-06-12 5:00:52 PM ******/
CREATE FUNCTION [dbo].[mapAryValue] (@varAry varchar(4000), @iAryPos int, @varDelim varchar(10))   

RETURNS varchar(75)

BEGIN 
	DECLARE @dtMaxDate datetime
	DECLARE @i as int
	DECLARE @iTmpPosStart as int
	DECLARE @iTmpPosEnd as int
	DECLARE @iLen as int
	DECLARE @varTmp as varchar(2000)
		
	/*
	DECLARE @varAry varchar(4000)
	DECLARE @iAryPos int
	DECLARE @varDelim varchar(10)
	
	SET		@varAry = 'Field1, Field2, Field3, Field4'
	SET		@iAryPos = 2
	SET		@varDelim = ','
	*/
	
	SET @iLen = len(@varAry)
	
	SET @iTmpPosStart = 0
	SET @iTmpPosEnd = 1
	SET @varTmp = ''
	SET @i = 1
	
	WHILE @i <= @iAryPos and @iTmpPosEnd < @iLen
	BEGIN
	  	SET @iTmpPosEnd  = cast(CHARINDEX(@varDelim, @varAry,@iTmpPosStart+1) as varchar)
		IF ( @iTmpPosEnd > 0 )
			SET @varTmp = LTRIM(RTRIM(Substring(@varAry,@iTmpPosStart+1,@iTmpPosEnd-1-@iTmpPosStart)))
	    ELSE
	    	SET @varTmp = LTRIM(RTRIM(Substring(@varAry,@iTmpPosStart+1,@iLen-@iTmpPosStart)))
	  	SET @i = @i + 1
		SET @iTmpPosStart = @iTmpPosEnd
	END
	
	RETURN @varTmp
END




GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO





