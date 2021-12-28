
CREATE PROCEDURE [stage].[stp_S_AdminByLANID]

(
@LanID varchar(25),
@GroupEmployerID int
)

/******************************************************************************************
PROCEDURE NAME:	stp_S_AdminByLANID
AUTHOR:		Subhash Darisipudi
DATE CREATED:	06/1/2012
DESCRIPTION:	Returns Administration data for the LANID supplied
USED AT 	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/

AS

If Exists(select * from Administration where AgentMasterKey = @LanID and GroupemployerID = @GroupemployerID)
	begin
		SELECT TOP 1 A.UserName,
			A.LogonID,
			0 AS CampusConfigTypeFlag,
			A.FirstName,
			A.LastName,
			E.EmployersID,
			A.Email,
			A.eeAdminRoleGroupID,
			0 AS MultipleEmpFlag,
			A.AdministrationID,
			A.AgentMasterKey AS LanID,
			A.TerminationDate
		FROM Administration A
			INNER JOIN Employers E on A.Groupemployerid = E.GroupEmployerID
		WHERE A.GroupEmployerID = @GroupEmployerID AND
			A.AgentMasterKey = @LanID 
		Order By E.EmployersID asc, A.eeAdminRoleGroupID asc -- Highest access
	end
Else
	begin
		SELECT TOP 1 A.UserName,
			A.LogonID,
			0 AS CampusConfigTypeFlag,
			A.FirstName,
			A.LastName,
			E.EmployersID,
			A.Email,
			A.eeAdminRoleGroupID,
			0 AS MultipleEmpFlag,
			A.AdministrationID,
			A.AgentMasterKey AS LanID,
			A.TerminationDate
		FROM Administration A
			INNER JOIN Employers E on A.Groupemployerid = E.GroupEmployerID
		WHERE A.GroupEmployerID = @GroupEmployerID AND
			A.AgentMasterKey is NULL AND
			A.eeAdminRoleGroupID = 3 AND -- View Only 
			A.UserName like 'Copera_View'
		Order By E.EmployersID asc
	end


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

