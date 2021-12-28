SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ConfigureStepsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ConfigureStepsList]
GO

Create Procedure stp_S_ConfigureStepsList
	@LogonID int,
	@FunctionID int,
	@ServerID int = 0
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 11/22//2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Steps and Features that are accessible to the User in Config

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/
Declare @CurrentServerFlag tinyint
Declare @cmd varchar(5000)
Declare @WhereClause varchar(100)
Declare @WhereClause1 varchar(100)

Set @WhereClause = ''
Set @WhereClause1 = ''
BEGIN
	
	If @ServerID is not null and @ServerID > 0
		Select @CurrentServerFlag = CNFCurrentServerFlag from  CNF_ServerInformation_Sys Where CNFServerInfoID = ltrim(@ServerID)
	Else
		Set @CurrentServerFlag = 1
		
	If @CurrentServerFlag = 0
		BEGIN
			Set @WhereClause = '  AND fe.CNFFeatureID NOT IN (68,69,64) '
			Set @WhereClause1 = '  WHERE fe.CNFFeatureID NOT IN (68,69,64) '
		END
		
	Set @cmd = ' Select st.CNFStepInformationID as StepID,CNFStepDescription as StepDescription,CNFStepNumber as StepNumber,
		(Select Count(*) from CNF_Features_SYS fe Inner Join CNF_StepInformation_SYS st ON fe.CNFStepInformationID = st.CNFStepInformationID AND st.CNFFunctionalityID = '+ltrim(@FunctionID)+'
	INNER JOIN CNF_RoleFeatures_SYS rf ON fe.CNFFeatureID = rf.CNFFeatureID INNER JOIN CNF_LogonRoles lr ON lr.CNFRolesID = rf.CNFRolesID and lr.CNFLogonID = '+ltrim(@LogonID)+' '+ltrim(@WhereClause1)+' ) as FeatureCount,
	fe.CNFFeatureID as FeatureID, CNFFeatureName as FeatureName,CNFURLPageName as FeatureURL,CNFDisplayOrder 
	as FeatureDisplayOrder,CNFFeatureDetailDesc as FeatureDescription,CNFAvailabilityFlag as ForNYFlag
	from 	CNF_StepInformation_SYS st 	INNER JOIN CNF_RoleSteps_SYS rs ON st.CNFStepInformationID = rs.CNFStepInformationID 
	INNER JOIN (CNF_LogonRoles lr INNER JOIN CNF_Logon l On	lr.CNFLogonID = l.CNFLogonID and l.CNFLogonID = '+ltrim(@LogonID)+')
	ON rs.CNFRolesID = lr.CNFRolesID 
	INNER JOIN (CNF_Features_SYS fe INNER JOIN CNF_RoleFeatures_SYS rfe ON fe.CNFFeatureID = rfe.CNFFeatureID 
	INNER JOIN CNF_LogonRoles lr1 ON rfe.CNFRolesID = lr1.CNFRolesID and lr1.CNFLogonID = '+ltrim(@LogonID)+')
	ON st.CNFStepInformationID = fe.CNFStepInformationID Where st.CNFFunctionalityID = '+ltrim(@FunctionID)
	
	Set @cmd = @cmd + @WhereClause + ' Order By st.CNFStepNumber,fe.CNFDisplayOrder  '

	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_ConfigureStepsList to configuser
GO
