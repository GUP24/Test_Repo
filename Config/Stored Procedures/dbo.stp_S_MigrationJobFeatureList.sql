SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_MigrationJobFeatureList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_MigrationJobFeatureList]
GO

CREATE Procedure stp_S_MigrationJobFeatureList	@EmployersID int = 0

AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/18/2003
	Created By		: Steven C
	Description		: This Procedure returns a list of Migration Job Features for the Config Migration pages.

	Modification Date	: 1/5/2005
	Modified By		: yogesh
	Description		: removed hard coded DB name from the sql statement.
**/

/** Test Variable Definition
Declare @LogonID int
Declare @CNFFunctionalityID int
Set @LogonID = 1
Set @CNFFunctionalityID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd nvarchar(2500)
BEGIN
	Exec stp_S_CampusDatabaseName 1, @CampDBName Output

	if @EmployersID = 0
	Begin
		Set @cmd = N'	Select	Distinct p.ProductName, o.OptionName, JobFeature.CNFProductsID, JobFeature.CNFOptionsID, JobFeature.CNFSynchJobID, JobFeature.CNFSynchFeatureID, Features.CNFFeatureName, Features.CNFFeatureID, JobFeature.CNFStatus, /*Messages.CNFCustomMessage,*/
										FeatureSys.CNFAvailabilityFlag
						From	CNF_SynchronizationFeature JobFeature Left Join CNF_Features_Sys Features ON JobFeature.CNFFeatureID = Features.CNFFeatureID
						Left Join '+ltrim(@CampDBName)+'.dbo.Products p ON JobFeature.CNFProductsID = p.ProductsID
						Left Join '+ltrim(@CampDBName)+'..dbo.Options o ON JobFeature.CNFOptionsID = o.OptionsID
						Inner Join CNF_Features_Sys FeatureSys on FeatureSys.CNFFeatureID = JobFeature.CNFFeatureID '
	End
	else
	Begin
		Set @cmd = N'	Select	Distinct 	p.ProductName, o.OptionName, JobFeature.CNFProductsID, JobFeature.CNFOptionsID, JobFeature.CNFSynchJobID, JobFeature.CNFSynchFeatureID, Features.CNFFeatureName, Features.CNFFeatureID, JobFeature.CNFStatus, /*Messages.CNFCustomMessage,*/
										FeatureSys.CNFAvailabilityFlag
						From	CNF_SynchronizationFeature JobFeature Left Join CNF_Features_Sys Features ON JobFeature.CNFFeatureID = Features.CNFFeatureID
						Left Join '+ltrim(@CampDBName)+'.dbo.Products p ON JobFeature.CNFProductsID = p.ProductsID
						Left Join '+ltrim(@CampDBName)+'.dbo.Options o ON JobFeature.CNFOptionsID = o.OptionsID
						Inner Join CNF_Features_Sys FeatureSys on FeatureSys.CNFFeatureID = JobFeature.CNFFeatureID
						Where	JobFeature.CNFEmployersID = '+ltrim(@EmployersID)
	End
	
	exec sp_executesql @cmd
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
