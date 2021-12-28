IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonByX]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonByX]
GO

SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		PersonByX
CAMPUS VERSION: 4.5
DATE CREATED:	07/19/2002
AUTHOR: 	Subhash Darisipudi

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________

********************************************************************************/
CREATE PROCEDURE dbo.stp_PersonByX
(
	@strValue varchar(150),
	@intColumnCode int
)
WITH ENCRYPTION
AS
declare @cmd varchar(8000)
/*
Column Code:
1 for MapperID
*/
set @cmd = 'SELECT P.*, 
	POV.OrgField1ID,  POV.OrgField2ID, POV.OrgField3ID, POV.OrgField4ID, POV.OrgField5ID, POV.OrgField6ID, POV.OrgField7ID, 
	POV.OrgField8ID, POV.OrgField9ID, PSV.Salary1Value, PSV.Salary2Value, PSV.Salary3Value, PSV.Salary4Value, PSV.Salary5Value, 
	PSV.Salary6Value, PSV.Salary7Value, POD.OrgDate1, POD.OrgDate2, POD.OrgDate3, POD.OrgDate4, POD.OrgDate5, 
	PIV.InfoField1, PIV.InfoField2, PIV.InfoField3, PIV.InfoField4, PIV.InfoField5, PIV.InfoField6, PIV.InfoField7, PIV.InfoField8
	FROM 	Persons P Left Outer JOIN PersonOrgValue POV ON P.PersonsID = POV.PersonsID 
		Left Outer JOIN PersonSalaryValue PSV ON P.PersonsID = PSV.PersonsID 
		Left Outer JOIN PersonOrgDateValue POD ON P.PersonsID = POD.PersonsID 
		Left Outer JOIN PersonInfoValue PIV ON P.PersonsID = PIV.PersonsID
	
	WHERE '
if @intColumnCode = 1
	set @cmd = @cmd + 'P.MapperID = "' + @strValue + '"'
exec(@cmd)
      
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_PersonByX]  TO [eeCampus]
GO