
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_RoundingValue]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_RoundingValue]
GO

SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO

-- OK for Campus 4.0 - PK
CREATE Procedure dbo.Stp_RoundingValue
(
@CurrVal1 decimal(18,8),  @RoundingRuleID int , @ReturnVal decimal(18,8) output
)
as

/********************************************************************************
FOR:		RoundingValue
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
01/17/2003	Tamara		Changed float to decimal
02/09/2006	Carlis		TD 4907 - round down 0.01 when value 0 results in -0.01
********************************************************************************/

--select @CurrVal ,  @RoundingRuleID 

declare @eeRoundingRulesID int
declare @eeRoundingDirectionsID  int
declare @RoundingPrecision decimal(18,8)
declare @RoundingName varchar(50)
declare @TempVal decimal(18,5)
declare @CurrVal decimal(18,5)
declare @RVal int

Set Nocount on
Set @CurrVal = cast (@CurrVal1 as decimal(18,5))
--Select '0 ----------', @CurrVal
select @eeRoundingRulesID = eeRoundingRulesID, @eeRoundingDirectionsID = eeRoundingDirectionsID, @RoundingPrecision = RoundingPrecision from eeRoundingRules where eeRoundingRulesID = @RoundingRuleID

select @RoundingName = Name from eeRoundingDirections where eeRoundingDirectionsID = @eeRoundingDirectionsID
if  (@RoundingPrecision = 0.1)
	begin
		set @CurrVal = @CurrVal * 10
		Set @RVal = @CurrVal
		
		If @RVal != @CurrVal
			exec stp_Round @CurrVal,1, @RoundingName, @TempVal output
		ELSE
			Set @TempVal = @CurrVal
			
		set @TempVal = @TempVal / 10
		set @ReturnVal = @TempVal
	end
else if 	(@RoundingPrecision = 0.01)
	begin
		--Select '1 ---- ' , @CurrVal
		set @CurrVal = @CurrVal * 100
		Set @RVal = @CurrVal
		
		If @RVal != @CurrVal
			exec stp_Round @CurrVal,1, @RoundingName, @TempVal output
		ELSE
			Set @TempVal = @CurrVal

		set @TempVal = @TempVal/100
		set @ReturnVal = @TempVal
	end
else
	begin
		exec stp_Round @CurrVal, @RoundingPrecision, @RoundingName, @ReturnVal output
	end

GO

SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO



