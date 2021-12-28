
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Will Calculate Goal Amount Based on Present Contribution of Employee and his
		/her Last contribution
CAMPUS VERSION: 4.5
DATE CREATED:	1/08/2003
AUTHOR: 	Pradeep Kumar
USED AT		Used for Automatic Recost calculation Schedule Job trigger by Cost processing table.
		Not Used in the COM Component.
MODIFICATION HISTORY:
DATE       	MODIFIED BY	DESCRIPTION
_______________________________________________________________________________
8/12/2005	Subhash		Number of Remaining Pay checks calculation is moved to new procedure.
********************************************************************************/

CREATE PROCEDURE stage.Stp_CalculateNextYearGoalAmount
(
@intPersonsID int,
@intEmployersID int,
@intProductsID int,
@intEventID int,
@datEventDate smalldatetime,
@PresentContribution Decimal(18,8),
@fltGoalAmount Decimal(18,8) output,
@intOptionID int = 0
)

AS

Declare @intRemNumPayChecks int, @datEffDate SmallDateTime

exec stp_GetNextYearEffectiveDate @intPersonsID, @intEmployersID, @intProductsID, @intEventID , @datEventDate, Null ,@datEffDate OUTPUT, @intOptionID

exec stp_NextYearNumberOfPayChecksRemaining @intPersonsID, @intProductsID, @intEmployersID, @datEffDate, @intRemNumPayChecks OUTPUT

SELECT @fltGoalAmount = @PresentContribution * @intRemNumPayChecks


IF @fltGoalAmount IS NULL
	SELECT  @fltGoalAmount = 0


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
