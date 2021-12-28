SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonsPerLocationForUser]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonsPerLocationForUser]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonsPerLocationForUser
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonsPerLocationForUser]
(
	@intAdminID	INT,
	@intPersonsID	INT,
	@intEmpLocId	INT
)
WITH ENCRYPTION
AS

IF @intAdminID = -1
BEGIN
	SELECT 	0 'HaveAccess', * 
	FROM	persons P, 
		Classes C, 
		EmployersLocation E
	WHERE P.eeClassID = C.eeClassID 
	AND E.EmployersLocationID = P.EmployersLocationID 
	AND C.EmployersID = E.EmployersID 
	AND P.eeClassID = C.eeClassID 
	AND E.EmployersLocationID = @intEmpLocId
	ORDER BY	P.LastName, 
			P.FirstName
END
ELSE
BEGIN
	SELECT 	1 'HaveAccess', 
		P.*, 
		C.*, 
		E.*
	FROM 	Administration, 
		EmpLocationAdmin, 
		EmployersLocation E, 
		Persons P, 
		Classes C
	WHERE Administration.AdministrationID = EmpLocationAdmin.AdministrationID
	AND EmpLocationAdmin.EmployersLocationID = E.EmployersLocationID
	AND E.EmployersLocationID = P.EmployersLocationID 
	AND P.eeClassID = C.eeClassID
	AND E.EmployersLocationID = @intEmpLocId
	AND E.EmployersID = C.EmployersID 
	AND Administration.AdministrationID = @intAdminID
        
	UNION
        
	SELECT 	0 'HaveAccess', 
		P.*, 
		C.*, 
		E.*
	FROM 	Administration, 
		EmployersLocation E, 
		Persons P, 
		Classes C, 
		Employers EP
	--WHERE Administration.EmployersID = EP.EmployersID 
	WHERE EP.EmployersID = E.EmployersID
	AND E.EmployersID = C.EmployersID 
	AND E.EmployersLocationID = P.EmployersLocationID
	AND P.eeClassID = C.eeClassID
	AND E.EmployersLocationID = @intEmpLocId
	AND E.EmployersLocationID NOT IN (SELECT DISTINCT ELA.EmployersLocationID 
						FROM 	EmpLocationAdmin ELA, 
							Administration 
						WHERE Administration.AdministrationID = ELA.AdministrationID 
						AND Administration.AdministrationID = @intAdminID
        
						UNION

						SELECT DISTINCT EL.EmployersLocationID 
						FROM 	Administration, 
							EmployersLocation EL 
						--WHERE EL.EmployersID <> Administration.EmployersID 
						WHERE Administration.AdministrationID = @intAdminID)
        
	ORDER BY 	P.LastName, 
			P.FirstName        
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonsPerLocationForUser]  TO [eeCampus]
GO