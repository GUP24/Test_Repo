SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonsForUserPerLocPerLastPerFirst]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonsForUserPerLocPerLastPerFirst]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonsForUserPerLocPerLastPerFirst
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonsForUserPerLocPerLastPerFirst]
(
	@intAdminID	INT,
	@intLocationId	INT,
	@intPersonsID	INT,
	@strLNStartWith	VARCHAR(30),
	@strFNStartWith	VARCHAR(30)
)
WITH ENCRYPTION
AS
DECLARE @strSQL 	VARCHAR(2000)
DECLARE @strSQL1 	VARCHAR(300)
DECLARE @strSQL2 	VARCHAR(2000)
DECLARE @strSQL3	VARCHAR(200)
DECLARE @strSQL4	VARCHAR(2000)
DECLARE @strSQL5	VARCHAR(2000)

SELECT @strSQL1 = ''

IF @intLocationId <> 0 
	SELECT @strSQL1 = @strSQL1 + " AND P.EmployersLocationID = " + STR(@intLocationId)
        
IF @strLNStartWith <> ""
	SELECT @strSQL1 = @strSQL1 + " and P.LastName like '" + @strLNStartWith + "%'"
        
IF @strFNStartWith <> ""
	SELECT @strSQL1 = @strSQL1 + " and P.FirstName like '" + @strFNStartWith + "%'"


SELECT @strSQL3 = " ORDER BY P.LastName,P.FirstName "

IF @intAdminID = -1
BEGIN
	SELECT @strSQL2 = "SELECT	0 'HaveAccess', * " + 
		" FROM 	persons P, " +
		" Classes C, " +
		" EmployersLocation E " +
		" WHERE 	P.eeClassID = C.eeClassID " +
		" AND E.EmployersLocationID = P.EmployersLocationID " +
		" AND C.EmployersID = E.EmployersID " +
		" AND P.eeClassID = C.eeClassID " +
		" AND E.EmployersID = (SELECT E.EmployersID " +
		" FROM 	EmployersLocation, " +
		" Persons " +
		" WHERE EmployersLocation.EmployersLocationID = Persons.EmployersLocationID " +
		" and PersonsID = " 

	SELECT @strSQL = @strSQL2 + STR(@intPersonsID) + @strSQL1 + ')' + @strSQL3

	EXEC (@strSQL)
END
ELSE
BEGIN
SELECT @strSQL2 = " SELECT 1 'HaveAccess', " +
		  " P.*, " +
		  " C.*, " +
	       	  " E.* " +
		  " FROM Administration, " +
		  " EmpLocationAdmin, " +
		  " EmployersLocation E, " +
	 	  " Persons P, " +
                  " Classes C " +
		  " WHERE Administration.AdministrationID = EmpLocationAdmin.AdministrationID " +
		  " AND EmpLocationAdmin.EmployersLocationID = E.EmployersLocationID " +
		  " AND E.EmployersLocationID = P.EmployersLocationID " +
		  " AND P.eeClassID = C.eeClassID " +
		  " AND E.EmployersID = C.EmployersID " +
		  " AND Administration.AdministrationID = "

SELECT @strSQL4 = " UNION " +
		  " SELECT 0 'HaveAccess', " +
		  " P.*, " +
		  " C.*, " +
		  " E.* " +
		  " FROM Administration, " +
		  " EmployersLocation E, " +
		  " Persons P, " +
		  " Classes C, " +
	 	  " Employers EP " +
		  --where Administration.EmployersID = EP.EmployersID " +
		  " WHERE EP.EmployersID = E.EmployersID " +
		  " AND E.EmployersID = C.EmployersID " +
		  " AND E.EmployersLocationID = P.EmployersLocationID " +
		  " AND P.eeClassID = C.eeClassID " +
		  " AND E.EmployersLocationID NOT IN (SELECT DISTINCT ELA.EmployersLocationID " +
		  " FROM EmpLocationAdmin ELA, " +
		  " Administration " +
		  " WHERE Administration.AdministrationID = ELA.AdministrationID " +
		  " AND Administration.AdministrationID = " 

SELECT @strSQL5 = " UNION " +
		  " SELECT DISTINCT EL.EmployersLocationID " +
		  " FROM Administration, " +
		  " EmployersLocation EL " +
	   	   --WHERE EL.EmployersID <> Administration.EmployersID " +
		  " WHERE Administration.AdministrationID = " 
        
	SELECT @strSQL = @strSQL2 + STR(@intAdminID) + @strSQL1 + @strSQL4 + STR(@intAdminID) + 
			 @strSQL5 + STR(@intAdminID) + ')' + @strSQL1 + @strSQL3

	EXEC (@strSQL)        
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonsForUserPerLocPerLastPerFirst]  TO [eeCampus]
GO
