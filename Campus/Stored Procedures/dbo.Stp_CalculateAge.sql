
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_CalculateAge]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_CalculateAge]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/***********************************************************************************
CREATE DATE	02/09/2001
AUTHOR		PRADEEP KUMAR
DESCRIPTION	CALCULATE AGE BASED ON Base Date and reference date

MODIFICATION HISTORY
Date		Chnaged BY	Description	
02/09/2001    	Pradeep Kumar
08/15/2001    	Karen           Rewrote to fit new schema, using BaseDate requirements 
                                to calculate age. 
09/27/2001    	Karen           New rows added to eeAgeFields, need to handle
07/09/2002	Pradeep Kumar	Complete Logic is Changed 	 		
***********************************************************************************/
CREATE Procedure dbo.Stp_CalculateAge
(
    @BaseDate smalldatetime ,
    @ReferenceDate smalldatetime ,     
    @Age int output
)
WITH ENCRYPTION
as

declare @iAge int
declare @TempYear varchar(10)
declare @TempMonth varchar(10)
declare @TempDay varchar(10)
declare @TempRefDate varchar(40)
declare @FinalDate smalldatetime

set @iAge = datediff(yyyy, @BaseDate, @ReferenceDate)

set @TempYear = ltrim(str(datepart(yyyy, @ReferenceDate)))
set @TempMonth = ltrim(str(datepart(mm, @BaseDate)))
set @TempDay = ltrim(str(datepart(dd, @BaseDate)))
set @TempRefDate = (@TempYear+'/'+@TempMonth+'/'+@TempDay)

if (isdate(@TempRefDate) = 0)  and (@TempMonth = 2) and (@TempDay >= 29)
	begin
		set @TempDay = 28
		set @TempRefDate =  (@TempYear+'/'+@TempMonth+'/'+@TempDay)
	end

set @FinalDate = convert(smalldatetime,@TempRefDate,101)
if @ReferenceDate < @FinalDate
	begin
		set @iAge = @iAge - 1
	end
set @Age = @iAge
return

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Stp_CalculateAge]  TO [eeCampus]
GO

