if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_FindAllLocByAdminIDByEmpID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_FindAllLocByAdminIDByEmpID]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		For Administration and Location management
CAMPUS VERSION: 4.5
DATE CREATED:	07/02/2002
AUTHOR: 	Tamara

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION

********************************************************************************/
CREATE PROCEDURE dbo.stp_FindAllLocByAdminIDByEmpID
(
	@AdminID Int,
	@EmployersID int,
	@SuperAdminID int
)

WITH ENCRYPTION
AS
Declare  @StrSQL VarChar(2000)

	set @StrSQL = "SELECT DISTINCT ELA.EmployersLocationID, EL.Name, ELA.EmployersID, " +
                "CASE WHEN ELA.EmployersLocationID IN " +
                "(SELECT ELA.EmployersLocationID From EmpLocationAdmin ELA " +
                "WHERE AdministrationID = " + Str(@AdminID) + ") THEN '1' ELSE '0' END AS HaveAccess " +
                "FROM EmpLocationAdmin ELA INNER JOIN EmployersLocation EL ON " +
                "ELA.EmployersLocationID = EL.EmployersLocationID " +
                "Where ELA.EmployersID = " + Str(@EmployersID) + " and ELA.AdministrationID = " + str(@SuperAdminID)
	exec (@StrSQL)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_FindAllLocByAdminIDByEmpID]  TO [eeCampus]
GO
