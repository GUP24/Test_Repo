
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetOEPersonDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetOEPersonDetails]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_GetOEPersonDetails(
@vPersonsID int
)
WITH ENCRYPTION
AS

/********************************************************************************
FOR:		GetOEPersondetails
CAMPUS VERSION: 3.0
DATE CREATED:	10/9/00
AUTHOR: 	PKumar
DESCRIPTION:	Will return all person details with Next year pay cycle and Salaries. 
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
02/09/2001	PKumar		
05/25/2001	PKumar		for eeCampus (Tenet)
06/05/02	Subhash		Procedure Encrypted

********************************************************************************/

SELECT 	P.*,    NYS.* ,  NYP.NbOfPayChecks
FROM 	Persons P 
	INNER JOIN    NextYearSalaries NYS 
	ON P.PersonsID = NYS.PersonsID and P.EmployersID = NYS.EmployersID
    	INNER JOIN  NextYearPayCycle NYP 
	ON NYS.PayCycleID = NYP.PayCycleID and NYS.EmployersID = NYP.EmployersID
Where 	P.PersonsID = @vPersonsID

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_GetOEPersonDetails]  TO [eeCampus]
GO


