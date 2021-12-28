IF EXISTS (SELECT  * FROM sysobjects WHERE ID = object_id(N'[dbo].[stp_EmployersIDbyLogonID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[stp_EmployersIDbyLogonID]
GO

SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Get information about Employers 
CAMPUS VERSION: 4.5
DATE CREATED:	07/05/2002
AUTHOR: 	Tamara
DESCRIPTION:	Will return the information about employer based on admin logon info 
		and also whether that admin cab manage multiple Employer or not.
MODIFICATION HISTORY:
DATE       	MODIFIED BY         	DESCRIPTION
01/09/2003	Pradeep			Add Encryption Logic
********************************************************************************/
CREATE PROCEDURE dbo.stp_EmployersIDbyLogonID 
	@LogonID int,
	@EmployersID int output,
	@MultipleEmpFlag tinyint output
With Encryption
AS

Declare @AdministrationID int
Declare @CountEmpID int

Set nocount on 
SELECT Top 1 
    @EmployersID = ELA.EmployersID, 
    @AdministrationID = A.AdministrationID
FROM EmpLocationAdmin  ELA INNER JOIN
    Administration A ON 
    ELA.AdministrationID = A.AdministrationID
WHERE A.LogonID = @LogonID order by EmployersID

If @EmployersID is null 
	Begin
    	set @EmployersID = 0
	End

SELECT @CountEmpID = Count(Distinct EmpLocationAdmin.EmployersID)
FROM EmpLocationAdmin
WHERE EmpLocationAdmin.AdministrationID = @AdministrationID	
 
If @CountEmpID > 1 
        set @MultipleEmpFlag = 1
Else 	
	set @MultipleEmpFlag = 0

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_EmployersIDbyLogonID]  TO [eeCampus]
GO
