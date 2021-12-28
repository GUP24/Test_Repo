if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_SetAdminFeatureByRow]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_SetAdminFeatureByRow]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		[New Employee / Person Coverage..]
CAMPUS VERSION: [4.x]
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   	[Your Name]         	[Description of Change]
11/2/2004	Carlis Knight		6.0 Functionality - Also changed from dynamic query to standard query
8/4/2006	Subhash			"Admin Account" Group Feature check for Enroller is included; TD 6057
********************************************************************************/

CREATE PROCEDURE dbo.Stp_SetAdminFeatureByRow
	@EmployersID Int,
        @AdminID Int, 
        @GroupEmpID Int,
        @AdminRoleGroupID Int,
        @RowNo Int

AS

SET NOCOUNT ON
--Begin Test Data
--Declare @EmployersID Int,@AdminID Int, @GroupEmpID Int,@AdminRoleGroupID Int,@RowNo Int
--Select @EmployersID =1,@AdminID =3, @GroupEmpID =1,@AdminRoleGroupID =1,@RowNo =2
--End Test Data

Declare @FeCount int
Create table #AdminFeaturesTbl (eeFeaturesID int, URLLink varchar(100),EmployersFeaturesName varchar(100), FeaturesDisplayOrder int, EmployersID int, AuditLogonID int )
Set @FeCount = 0
If @AdminRoleGroupID = 4
Begin
	INSERT INTO #AdminFeaturesTbl
		exec Stp_SetAdminFeature @EmployersID, @AdminID, @GroupEmpID, @AdminRoleGroupID, 66
	select @FeCount= Count(*) From #AdminFeaturesTbl
End

drop table #AdminFeaturesTbl

SELECT 	eeF.eeFeaturesID, eeF.URLLink, EF.EmployersShortFeatureName as EmployersFeaturesName, 
    	eeF.RowDisplayOrder as FeaturesDisplayOrder, EF.EmployersID, EF.AuditLogonID 
FROM 	eeFeatures eeF 
	INNER JOIN EmployersFeatures EF ON eeF.eeFeaturesID = EF.eeFeaturesID 
	INNER JOIN eeAdminRoleGroupFeatureMatrix eeARFM ON eeF.eeFeaturesID = eeARFM.eeFeatureID  
	INNER JOIN Administration A ON eeARFM.eeAdminRoleGroupID = A.eeAdminRoleGroupID 
WHERE 	eeARFM.eeAdminRoleGroupID = @AdminRoleGroupID  
	AND A.AdministrationID = @AdminID
	AND EF.EmployersID = 0 
	AND EF.GroupEmployerID = @GroupEmpID
	AND eeF.RowNumber = @RowNo
	AND eeF.eeFeaturesID = CASE WHEN ((@AdminRoleGroupID <> 4) OR (@AdminRoleGroupID = 4  AND @FeCount > 0)) THEN eeF.eeFeaturesID
				WHEN @AdminRoleGroupID = 4  AND @FeCount = 0 THEN CASE WHEN eeF.eeFeaturesID <> 66 THEN eeF.eeFeaturesID ELSE 0 END
				END

ORDER BY eeF.RowDisplayOrder
     
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
