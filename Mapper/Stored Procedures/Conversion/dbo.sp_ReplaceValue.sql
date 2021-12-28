SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ReplaceValue    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ReplaceValue]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ReplaceValue]
GO


/****** Object:  Stored Procedure dbo.sp_ExecBusinessRule ******/
/****** Procedure to apply business rules on the data     ******/
CREATE procedure [dbo].[sp_ReplaceValue] (	@intEmployersId int, 
				      	@intJobId int,
				  	@intColName nVarchar(255),
					@Value nVarchar(255))

AS
DECLARE @intRetVal Varchar(20) 

	SELECT @intRetVal = ISNULL(DecodeValue,-100)
	FROM Conversion
	WHERE MapEmployersID = @intEmployersId
	AND MapJobsID = @intJobId
	AND UPPER(RTRIM(LTRIM(ColumnName))) = UPPER(RTRIM(LTRIM(@intColName)))
	AND UPPER(RTRIM(LTRIM(CodeValue))) = UPPER(RTRIM(LTRIM(@Value))) 

Return(@intRetVal)

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

