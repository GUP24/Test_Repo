SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmpFeaturesMessages]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmpFeaturesMessages]
GO
Create Procedure stp_S_EmpFeaturesMessages
	@GroupEmployerID int,
	@eeFeatureList varchar(100),
	@CNFServerInfoID int,
	@StdMessage varchar(1000) Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By		:
	Description		:

	Modification Date	:
	Modified By		:
	Description		:
**/
/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)

BEGIN

	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @StdMessage  = ' The Group Features to be deleted have the following subfeatures associated to the Clients for the Group'

	Set @cmd = 'Select eef.Name as FeatureName,eef.Description as Description,	eef1.Name as GroupFeatureName,	
			ef.EmployersID,ef.GroupEmployerID,e.Name as EmployerName
			from ('+ltrim(@CampDBName)+'.dbo.eeFeatures eef LEFT OUTER  JOIN '+ltrim(@CampDBName)+'.dbo.eeFeatures eef1 ON eef1.eeFeaturesID = eef.FeatureBelongToID)
			INNER JOIN  ('+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON ef.EmployersID = e.EmployersID)
			ON eef.eeFeaturesID = ef.eeFeaturesID  and  ef.GroupEmployerID = '+ltrim(@GroupEmployerID)+' AND ef.EmployersID > 0
			Where (eef.CategoryID = 3 and eef.FeatureBelongToID != 0) and eef.FeatureBelongToID IN ('+ltrim(@eeFeatureList)+')
			Order By eef.CategoryID Desc , eef.FeatureBelongToID,eef.Name'
--		print @cmd	
		Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

