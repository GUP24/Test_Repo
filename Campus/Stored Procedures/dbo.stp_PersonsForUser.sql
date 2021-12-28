SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonsForUser]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonsForUser]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonsForUser
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonsForUser]
(
	@intPersonsID	INT,
	@intAdminID	INT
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
	AND E.EmployersID = (SELECT 	E.EmployersID 
				FROM 	EmployersLocation, 
					Persons 
				WHERE EmployersLocation.EmployersLocationID = Persons.EmployersLocationID
				AND PersonsID = @intPersonsID)
	ORDER BY	LastName,
			FirstName

END
ELSE
BEGIN
	SELECT 	1 'HaveAccess', 
		P.*, 
		C.*, 
		E.*
	FROM 	Administration A, 
		EmpLocationAdmin ELA, 
		EmployersLocation E, 
		Persons P, 
		Classes C
	WHERE A.AdministrationID = ELA.AdministrationID 
	AND ELA.EmployersLocationID = E.EmployersLocationID 
	AND E.EmployersLocationID = P.EmployersLocationID 
	AND P.eeClassID = C.eeClassID 
	AND E.EmployersID = C.EmployersID 
	AND A.AdministrationID = @intAdminID

	UNION
        
        SELECT 	0 'HaveAccess', 
		P.*, 
		C.*, 
		E.*
	FROM 	Administration A, 
		EmployersLocation E, 
		Persons P, 
		Classes C, 
		EmpLocationAdmin ELA, 
		Employers EP
	WHERE A.AdministrationID = ELA.AdministrationID 
	AND ELA.EmployersLocationID = E.EmployersLocationID 
	AND EP.EmployersID = E.EmployersID 
	AND E.EmployersID = C.EmployersID 
	AND E.EmployersLocationID = P.EmployersLocationID 
	AND P.eeClassID = C.eeClassID 
	AND E.EmployersLocationID NOT IN (SELECT DISTINCT ELA.EmployersLocationID
						FROM 	EmpLocationAdmin ELA, 
							Administration A
						WHERE A.AdministrationID = ELA.AdministrationID 
						AND A.AdministrationID = @intAdminID 
						Union 
						SELECT DISTINCT EL.EmployersLocationID 
						FROM 	Administration A, 
							EmployersLocation EL
						WHERE EL.EmployersID NOT IN (SELECT el.EmployersID
										FROM 	Administration A, 
											EmployersLocation EL, 
											EmpLocationadmin ELA
										WHERE A.AdministrationID = ELA.AdministrationID 
										AND EL.EmployersLocationID = ELA.EmployersLocationID) 
						AND A.AdministrationID = @intAdminID)
	ORDER BY	P.LastName, 
			P.FirstName

END        
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonsForUser]  TO [eeCampus]
GO