
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonByID]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonByID]
GO

SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_PersonByID
(
	@intPersonsID int
)
WITH ENCRYPTION
AS
--================Verified for campus 4.5 -- Pk ================================
/********************************************************************************
FOR:		PersonByID
CAMPUS VERSION: 4.5
DATE CREATED:	06/12/2002
AUTHOR: 	Subhash

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
02/07/2003	sdarisipudi	New table PersonAdditionalInfo data queried for Campus5.0
********************************************************************************/


SELECT 	P.*, 
	POV.OrgField1ID,  POV.OrgField2ID, POV.OrgField3ID, POV.OrgField4ID, POV.OrgField5ID, POV.OrgField6ID, POV.OrgField7ID, POV.OrgField8ID, POV.OrgField9ID, 
	PSV.Salary1Value, PSV.Salary2Value, PSV.Salary3Value, PSV.Salary4Value, PSV.Salary5Value, PSV.Salary6Value, PSV.Salary7Value, 
	POD.OrgDate1, POD.OrgDate2, POD.OrgDate3, POD.OrgDate4, POD.OrgDate5, 
	PIV.InfoField1, PIV.InfoField2, PIV.InfoField3, PIV.InfoField4, PIV.InfoField5, PIV.InfoField6, PIV.InfoField7, PIV.InfoField8,
	PAI.EthnicCode, PAI.CitizenshipStatus, PAI.HealthRelatedCode, PAI.Height, PAI.Weight, PAI.SameMailingAddressFlag, PAI.MailingAddress, 
	PAI.MailingAddress1, PAI.MailingCity, PAI.MailingState, PAI.MailingZip, PAI.MailingCounty, PAI.MailingCountry

FROM 	Persons P Left Outer JOIN PersonOrgValue POV ON P.PersonsID = POV.PersonsID AND P.EmployersID = POV.EmployersID 
	Left Outer JOIN PersonSalaryValue PSV ON P.PersonsID = PSV.PersonsID AND P.EmployersID = PSV.EmployersID 
	Left Outer JOIN PersonOrgDateValue POD ON P.PersonsID = POD.PersonsID AND P.EmployersID = POD.EmployersID 
	Left Outer JOIN PersonInfoValue PIV ON P.PersonsID = PIV.PersonsID AND P.EmployersID = PIV.EmployersID 
	Left Outer JOIN PersonAdditionalInfo PAI ON P.PersonsID = PAI.PersonsID AND P.EmployersID = PAI.EmployersID 
	
WHERE	P.PersonsID = @intPersonsID
        
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_PersonByID]  TO [eeCampus]
GO