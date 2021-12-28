SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmpUserPasswordList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmpUserPasswordList]
GO
Create Procedure stp_S_EmpUserPasswordList
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/28/2002
	Created By			: Yogesh P
	Description			: This Procedure returns a list of user Password configuration for an employer

	Modification Date	:
	Modified By			:
	Description			:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)

BEGIN
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @EmployersID is NULL
		Set @EmployersID = 0

	Set @cmd = 'Select eeu.eeUserPasswordID,eeu.UserPasswordRuleName,eeu.DefaultRuleFlag,eeu.UserPasswordFlag as SysUserPasswordFlag,
				Case isnull(eup.EmployersID,0) when 0 then 0 Else 1 End  as IsConfigured,eup.UserPasswordFlag
				From '+ltrim(@CampDBName)+'.dbo.eeUserPassword eeu LEFT OUTER JOIN
				'+ltrim(@CampDBName)+'.dbo.EmployerUserPassword  eup ON eeu.eeUserPasswordID = eup.UserPasswordID
				AND  eup.EmployersID = '+ltrim(@EmployersID)+'  
				Order By eeu.UserPasswordFlag,eeu.UserPasswordRuleName '
--	print @cmd		
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

