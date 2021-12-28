SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_NumberOfPayChecksRemaining]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_NumberOfPayChecksRemaining]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_NumberOfPayChecksRemaining
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	Will return number of remaining pay check for Persons on Given effective date
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
8/11/2005	Subhash		Date comparision changed in the where clause, TD #3895
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_NumberOfPayChecksRemaining]
(
	@intPersonsID	INT,
	@intProductsID	INT,
	@intEmployersID	INT,
	@datEffDate	SMALLDATETIME,
	@intRemNumPayChecks INT OUTPUT
)

AS

DECLARE	@datPPStartDate	SMALLDATETIME,
	@datPPEndDate	SMALLDATETIME

IF GetDate() > @datEffDate
	SELECT @datEffDate = GetDate()

SELECT @datPPStartDate = ProductPlanStartDate,
	@datPPEndDate = ProductPlanEndDate
FROM Products 
WHERE ProductsID = @intProductsID

SELECT @intRemNumPayChecks = (SELECT COUNT(*) as RemainingPayChecks 
				FROM PayCycle 
				INNER JOIN PayCalendar ON PayCycle.PayCycleID = PayCalendar.PayCycleID 
				INNER JOIN Persons ON PayCycle.PayCycleID = Persons.PayCycleID 
				WHERE Persons.PersonsID = @intPersonsID
				AND PayCycle.EmployersID = @intEmployersID
				AND Datediff(d, @datEffDate, PayCalendar.PayrollSnapDate) >= 0
				AND Datediff(d, @datPPStartDate, PayCalendar.PayrollSnapDate) >= 0
				AND Datediff(d, @datPPEndDate, PayCalendar.PayrollSnapDate) <= 0)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
