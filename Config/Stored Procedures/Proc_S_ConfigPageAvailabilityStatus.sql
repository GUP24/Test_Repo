SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ConfigPageAvailabilityStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ConfigPageAvailabilityStatus]
GO

Create Procedure stp_S_ConfigPageAvailabilityStatus
	@EmployersID int,
	@LogonID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/06/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of features that are not accessible due to changes done in the configuration.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @CNFServerInfoID int
Declare @LogonID int

Set @LogonID = 3
Set @EmployersID = 17
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @BeneficiaryFlag tinyint,@DependentFlag tinyint,@EventCount int
Declare @WhereClause varchar(100)
Declare @CurrentServerFlag tinyint
Set @WhereClause = ''
BEGIN
	
	Select @CurrentServerFlag = CNFCurrentServerFlag from  CNF_ServerInformation_Sys Where CNFServerInfoID = ltrim(@CNFServerInfoID)
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	/** If the BeneficiaryShowFlag and the DependentShowFlag is set to 0 then the Dependent\Beneficiary Relations cannot be configured**/
	Set @cmd1 = N''+' Select @BeneficiaryFlag = BeneficiaryShowFlag, @DependentFlag = DependentShowFlag from '+ltrim(@CampDBName)+'.dbo.Employers Where
	EmployersID = '+ltrim(@EmployersID)
	Set @paramdef = N' @BeneficiaryFlag tinyint Output, @DependentFlag tinyint Output '
	Exec sp_executesql @cmd1,@paramdef,@BeneficiaryFlag Output, @DependentFlag Output
	
	/** Auto\Recalc Page cannot be configured unless Recalc Event is configured**/
	Set @cmd1 = N''+' Select @EventCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersEvents Where EmployersID = '+ltrim(@EmployersID)+' and eeEventsID = 56'
	Set @paramdef = N' @EventCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@EventCount Output

	If @BeneficiaryFlag  = 0 and @DependentFlag = 0
		Set @WhereClause = ' and fe.CNFFeatureID in (2'

	If @CurrentServerFlag  = 0
		BEGIN
			If len(@WhereClause) > 0
				Set @WhereClause = @WhereClause + ',68,69'
			Else
				Set @WhereClause = ' and  fe.CNFFeatureID in (68,69'
		END
		
	If @EventCount  = 0
		BEGIN
			If len(@WhereClause) > 0
				Set @WhereClause = @WhereClause + ',65)'
			Else
				Set @WhereClause = ' and  fe.CNFFeatureID in (65)'
		END
	Else
		BEGIN
			If len(@WhereClause) > 0
				Set @WhereClause = @WhereClause + ')'
		END
	
	If Not len(@WhereClause) = 0
		Set @cmd = 'Select fe.CNFFeatureID from CNF_Features_SYS fe INNER JOIN CNF_RoleFeatures_SYS rf ON fe.CNFFeatureID = rf.CNFFeatureID
		INNER JOIN CNF_LogonRoles lr ON rf.CNFRolesID = lr.CNFRolesID and lr.CNFLogonID = '+ltrim(@LogonID)+' '+ltrim(@WhereClause)
	Else
		Set @cmd = 'Select CNFFeatureID from CNF_Features_SYS Where CNFFeatureID NOT IN 	(Select CNFFeatureID from CNF_Features_SYS)' 
		
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ConfigPageAvailabilityStatus to configuser
GO
 

