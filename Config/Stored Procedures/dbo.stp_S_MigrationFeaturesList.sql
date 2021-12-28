SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_MigrationFeaturesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_MigrationFeaturesList]
GO

Create Procedure stp_S_MigrationFeaturesList
	@LogonID int,
	@MigrationTypes varchar(50),
	@CNFAvailabilityFlag int = 2

AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/16/2003
	Created By		: Steven C
	Description		: This Procedure returns a list of Features for the Config Migration pages.
				  Note: The @MigrationTypes param accepts a comma-delimited list of values.  If
				  a single value is passed in with no commas, it is handled in the CHARINDEX function.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @LogonID int
Declare @CNFFunctionalityID int
Set @LogonID = 1
Set @CNFFunctionalityID = 1
End Test Variable Definition **/

	if (@CNFAvailabilityFlag = 2)
		Begin
			/* This query builds a list containing a single feature and both current year and next year IDs. */
			Select features.CNFFeatureID as CYFeatureID, features.CNFFeatureName, features.CNFMigrationType, (select subq.CNFFeatureID from CNF_Features_Sys subq where subq.CNFFeatureName = features.CNFFeatureName And subq.CNFAvailabilityFlag = 1) as NYFeatureID
			From	CNF_Features_Sys Features Inner Join CNF_RoleFeatures_SYS RoleFeatures ON Features.CNFFeatureID = RoleFeatures.CNFFeatureID
				Inner Join CNF_LogonRoles LogonRoles ON RoleFeatures.CNFRolesID = LogonRoles.CNFRolesID
				Inner Join CNF_Logon Logon ON LogonRoles.CNFLogonID = Logon.CNFLogonID
			Where	Logon.CNFLogonID = @LogonID And CHARINDEX(',' + CONVERT(varchar, Features.CNFMigrationType) + ',', ',' + @MigrationTypes + ',') > 0 And features.CNFAvailabilityFlag = 0
			UNION
			Select (select subq.CNFFeatureID from CNF_Features_Sys subq where subq.CNFFeatureName = features.CNFFeatureName And subq.CNFAvailabilityFlag = 0) as CYFeatureID, features.CNFFeatureName, features.CNFMigrationType, features.CNFFeatureID as NYFeatureID
			From	CNF_Features_Sys Features Inner Join CNF_RoleFeatures_SYS RoleFeatures ON Features.CNFFeatureID = RoleFeatures.CNFFeatureID
				Inner Join CNF_LogonRoles LogonRoles ON RoleFeatures.CNFRolesID = LogonRoles.CNFRolesID
				Inner Join CNF_Logon Logon ON LogonRoles.CNFLogonID = Logon.CNFLogonID
			Where	Logon.CNFLogonID = @LogonID And CHARINDEX(',' + CONVERT(varchar, Features.CNFMigrationType) + ',', ',' + @MigrationTypes + ',') > 0 And features.CNFAvailabilityFlag = 1
			Order By features.CNFFeatureName
		End
	else
		Begin
			Select	Null as CYFeatureID, Features.CNFFeatureName, Features.CNFMigrationType, Features.CNFFeatureID as NYFeatureID
			from	CNF_Features_Sys Features Inner Join CNF_RoleFeatures_SYS RoleFeatures ON Features.CNFFeatureID = RoleFeatures.CNFFeatureID
				Inner Join CNF_LogonRoles LogonRoles ON RoleFeatures.CNFRolesID = LogonRoles.CNFRolesID
				Inner Join CNF_Logon Logon ON LogonRoles.CNFLogonID = Logon.CNFLogonID
			Where	Logon.CNFLogonID = @LogonID And CHARINDEX(',' + CONVERT(varchar, Features.CNFMigrationType) + ',', ',' + @MigrationTypes + ',') > 0 And features.CNFAvailabilityFlag = @CNFAvailabilityFlag
		End

GO

SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_S_MigrationFeaturesList to configuser
GO