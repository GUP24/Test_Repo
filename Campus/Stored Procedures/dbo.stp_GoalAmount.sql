SET QUOTED_IDENTIFIER OFF 
SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_GoalAmount]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_GoalAmount]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_GoalAmount
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/16/2002
DESCRIPTION:	Calculates Goal amount
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
02/10/2003	Pradeep		Change Float to decimal
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_GoalAmount]
(
	@intPersonsID		INT,
	@intProductsID		INT,
	@intEmployersID 	INT,
	@datEffDate		SMALLDATETIME,
	@fltPrevPayPeriodCost 	DECIMAL(18,2),
	@fltPayPeriodCost 	DECIMAL(18,2),
	@fltPrevGoalAmount 	DECIMAL(18,2),
	@fltGoalAmount		DECIMAL(18,2) OUTPUT
)
WITH ENCRYPTION
AS

SET NOCOUNT ON

DECLARE	@intNumPCRem	SMALLINT,
	@datPPStartDate	SMALLDATETIME,
	@datPPEndDate	SMALLDATETIME

IF GetDate() > @datEffDate
	SELECT @datEffDate = GetDate()

SELECT @datPPStartDate = ProductPlanStartDate,
	@datPPEndDate = ProductPlanEndDate
FROM Products 
WHERE ProductsID = @intProductsID

SELECT @intNumPCRem = (SELECT COUNT(*) as RemainingPayChecks 
			FROM PayCycle 
			INNER JOIN PayCalendar ON PayCycle.PayCycleID = PayCalendar.PayCycleID 
			INNER JOIN Persons ON PayCycle.PayCycleID = Persons.PayCycleID 
			WHERE Persons.PersonsID = @intPersonsID
			AND PayCycle.EmployersID = @intEmployersID
			AND PayCalendar.PayrollSnapDate >= @datEffDate
			AND PayCalendar.PayrollSnapDate >= @datPPStartDate
			AND PayCalendar.PayrollSnapDate <= @datPPEndDate)

IF @fltPrevGoalAmount IS NULL
	SELECT @fltPrevGoalAmount = 0

IF @fltPrevPayPeriodCost IS NUlL
	SELECT  @fltPrevPayPeriodCost = 0

IF @fltPayPeriodCost IS NULL
	SELECT  @fltPayPeriodCost = 0

SELECT @fltGoalAmount = (@fltPrevGoalAmount - @fltPrevPayPeriodCost * @intNumPCRem) + @fltPayPeriodCost * @intNumPCRem

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_GoalAmount]  TO [eeCampus]
GO