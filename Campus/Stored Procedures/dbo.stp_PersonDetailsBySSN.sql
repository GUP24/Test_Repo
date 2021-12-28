
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonDetailsBySSN]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonDetailsBySSN]
GO

SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Person Details By SSN
CAMPUS VERSION: 4.5
DATE CREATED:	07/03/2002
AUTHOR: 	Subhash

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________

********************************************************************************/
CREATE PROCEDURE dbo.stp_PersonDetailsBySSN
(
	@SSN varchar(11)
)
WITH ENCRYPTION
AS


SELECT 	P.*, 
	POV.OrgField1ID,  POV.OrgField2ID, POV.OrgField3ID, POV.OrgField4ID, POV.OrgField5ID, POV.OrgField6ID, POV.OrgField7ID, POV.OrgField8ID, POV.OrgField9ID, 
	PSV.Salary1Value, PSV.Salary2Value, PSV.Salary3Value, PSV.Salary4Value, PSV.Salary5Value, PSV.Salary6Value, PSV.Salary7Value, 
	POD.OrgDate1, POD.OrgDate2, POD.OrgDate3, POD.OrgDate4, POD.OrgDate5, 
	PIV.InfoField1, PIV.InfoField2, PIV.InfoField3, PIV.InfoField4, PIV.InfoField5, PIV.InfoField6, PIV.InfoField7, PIV.InfoField8

FROM 	Persons P INNER JOIN PersonOrgValue POV ON P.PersonsID = POV.PersonsID 
	INNER JOIN PersonSalaryValue PSV ON P.PersonsID = PSV.PersonsID 
	INNER JOIN PersonOrgDateValue POD ON P.PersonsID = POD.PersonsID 
	INNER JOIN PersonInfoValue PIV ON P.PersonsID = PIV.PersonsID
	
WHERE	P.SSN = @SSN
        
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_PersonDetailsBySSN]  TO [eeCampus]
GO