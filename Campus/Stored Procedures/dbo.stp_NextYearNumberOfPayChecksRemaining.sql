SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects WHERE ID = object_id(N'[dbo].[stp_NextYearNumberOfPayChecksRemaining]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_NextYearNumberOfPayChecksRemaining]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_NextYearNumberOfPayChecksRemaining
AUTHOR:		Subhash
DATE CREATED:	08/12/2005
DESCRIPTION:	Will return number of remaining pay checks count for Person on For NY effective date
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_NextYearNumberOfPayChecksRemaining]
(
	@intPersonsID	INT,
	@intProductsID	INT,
	@intEmployersID	INT,
	@datEffDate SMALLDATETIME,
	@intRemNumPayChecks INT OUTPUT
)

AS

SET NOCOUNT ON

Declare @datPPStartDate SmallDateTime, @datPPEndDate SmallDateTime 


SELECT @datPPStartDate = ProductPlanStartDate,
	@datPPEndDate = ProductPlanEndDate
FROM NextYearProducts 
WHERE ProductsID = @intProductsID

--select '@datPPStartDate', @datPPStartDate, '@datPPEndDate', @datPPEndDate,  '@datEffDate',@datEffDate
SELECT @intRemNumPayChecks = (SELECT COUNT(*) as RemainingPayChecks 
				FROM NextYearPayCycle 
				INNER JOIN NextYearPayCalendar ON NextYearPayCycle.PayCycleID = NextYearPayCalendar.PayCycleID 
				INNER JOIN NextYearSalaries ON NextYearPayCycle.PayCycleID = NextYearSalaries.PayCycleID 
				WHERE NextYearSalaries.PersonsID = @intPersonsID
				AND NextYearPayCycle.EmployersID = @intEmployersID
				AND Datediff(d, @datEffDate, NextYearPayCalendar.PayrollSnapDate) >= 0
				AND Datediff(d, @datPPStartDate, NextyearPayCalendar.PayrollSnapDate) >= 0
				AND Datediff(d, @datPPEndDate, NextyearPayCalendar.PayrollSnapDate) <= 0)

If @intRemNumPayChecks IS NULL
	Set @intRemNumPayChecks = 0

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
