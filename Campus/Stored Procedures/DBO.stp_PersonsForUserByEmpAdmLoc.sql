SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonsForUserByEmpAdmLoc]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonsForUserByEmpAdmLoc]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonsForUserByEmpAdmLoc
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonsForUserByEmpAdmLoc]
(
	@intEmpLocID	INT,
	@intEmployersID	INT,
	@intAdminID	INT,
	@strStartWith	VARCHAR(30)
)
WITH ENCRYPTION
AS

DECLARE @strSQL		VARCHAR(2000)
DECLARE @strSQL1	VARCHAR(300)
DECLARE @strSQL2	VARCHAR(2000)
DECLARE @strSQL3	VARCHAR(100)
DECLARE @strSQL4	VARCHAR(2000)
DECLARE @strSQL5	VARCHAR(100)
DECLARE @strSQL6	VARCHAR(200)


SELECT @strSQL1 = ""

IF @intEmpLocID <> 0
	SELECT @strSQL1 = " AND Persons.EmployersLocationID = " + STR(@intEmpLocID)

IF @strStartWith <> ""
	SELECT @strSQL1 = @strSQL1 + " AND Persons.LastName like '" + @strStartWith + "%'"

SELECT @strSQL2 = "SELECT 1 HaveAccess, " +
	" EmployersLocation.Name, " +
	" Persons.PersonsID, " +
	" Persons.eeClassID, " +
	" Persons.SSN, " +
	" Persons.Email, " +
	" Persons.FirstName, " + 
	" Persons.LastName, " +
	"Persons.WorkPhone " +
" FROM	Persons, " +
	" Administration, " +
	" EmpLocationAdmin, " +
	" EmployersLocation " +
" WHERE Persons.EmployersLocationID = EmpLocationAdmin.EmployersLocationID " +
" AND EmpLocationAdmin.AdministrationID = Administration.AdministrationID " +
" AND EmpLocationAdmin.EmployersLocationID = EmployersLocation.EmployersLocationID " +
" AND Administration.AdministrationID = " 

SELECT @strSQL3 = " AND Persons.EmployersID = "

SELECT @strSQL4 = " UNION " +
" SELECT 	0 HaveAccess, " +
	" EmployersLocation.Name, " +
	" Persons.PersonsID, " +
	" Persons.eeClassID, " +
	" Persons.SSN, " +
	" Persons.Email, " +
	" Persons.FirstName, " +
	" Persons.LastName, " +
	" Persons.WorkPhone " +
" FROM 	Persons, " +
	" Administration, " +
	" EmpLocationAdmin, " +
	" EmployersLocation " +
" WHERE Persons.EmployersLocationID = EmpLocationAdmin.EmployersLocationID " +
" AND EmpLocationAdmin.AdministrationID = Administration.AdministrationID " +
" AND EmpLocationAdmin.EmployersLocationID = EmployersLocation.EmployersLocationID " +
" AND EmpLocationAdmin.EmployersLocationID NOT IN (SELECT DISTINCT EmployersLocationID " +
						" FROM	EmpLocationAdmin, " +
							" Administration " +
						" WHERE EmpLocationAdmin.AdministrationID = Administration.AdministrationID " +
						" AND Administration.AdministrationID = " 


SELECT @strSQL5 = " ) AND Persons.EmployersID = " 

SELECT @strSQL6 = " ORDER BY 	Persons.LastName, " +
		" Persons.FirstName "

SELECT @strSQL = @strSQL2 + STR(@intAdminID) + @strSQL3 + STR(@intEmployersID) + 
		@strSQL1 + @strSQL4 + STR(@intAdminID) + @strSQL5 + STR(@intEmployersID) + 
		 @strSQL1 + @strSQL6

EXEC (@strSQL)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonsForUserByEmpAdmLoc]  TO [eeCampus]
GO