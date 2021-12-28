/* Template for Creating Stored Procedure */

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_EmployersForAdmin]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_EmployersForAdmin]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Administration and employers location matrix
CAMPUS VERSION: 4.5
DATE CREATED:	07/05/2002
AUTHOR: 	Tamara
DESCRIPTION:	Will return all the Employers that admin can manage.
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
********************************************************************************/
CREATE PROCEDURE dbo.stp_EmployersForAdmin
(
	@intAdmin Int
)

WITH ENCRYPTION
AS

Select DISTINCT EmpLocationAdmin.EmployersID, Name 
FROM EmpLocationAdmin INNER JOIN Employers ON 
EmpLocationAdmin.EmployersID = Employers.EmployersID 
Where EmpLocationAdmin.AdministrationID = @intAdmin

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_EmployersForAdmin]  TO [eeCampus]
GO
