/* Template for Creating Stored Procedure */

if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_SetAdminFeature]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_SetAdminFeature]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.Stp_SetAdminFeature
(
	@EmployersID Int,
        @AdminID Int, 
        @GroupEmpID Int,
        @AdminRoleGroupID Int,
        @FeatureID Int
                                            
)
AS

/********************************************************************************
FOR:		[New Employee / Person Coverage..]
CAMPUS VERSION: [4.x]
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
8/7/2006	Subhash		"Admin Account" Group Feature check for Enroller is included; TD 6057

********************************************************************************/
SET NOCOUNT ON

Declare  @StrSQL VarChar(2000)
set @StrSQL = ""

   If @FeatureID = 0 
     Begin
       set  @StrSQL = "SELECT eeF.eeFeaturesID, eeF.URLLink, EF.EmployersFeaturesName, " +
             " EF.FeaturesDisplayOrder, EF.EmployersID, EF.AuditLogonID " +
             "FROM eeFeatures eeF INNER JOIN EmployersFeatures EF ON " +
             "eeF.eeFeaturesID = EF.eeFeaturesID INNER JOIN " +
             "eeAdminRoleGroupFeatureMatrix eeARFM ON " +
             "eeF.eeFeaturesID = eeARFM.eeFeatureID  INNER JOIN Administration A ON " +
             "eeARFM.eeAdminRoleGroupID = A.eeAdminRoleGroupID  Where " +
             "eeARFM.eeAdminRoleGroupID = " + str(@AdminRoleGroupID) + " AND " +
             "A.AdministrationID = " + Str(@AdminID) + " AND " +
	     "EF.EmployersID = 0 AND " + 
             "EF.GroupEmployerID = " + str(@GroupEmpID) + " AND eeF.FeatureBelongToID = " + Str(@FeatureID) + " AND " +
	     "eeF.eeFeaturesID = CASE WHEN " + str(@AdminRoleGroupID) +"= 4 AND eeF.eeFeaturesID = 66 AND (SELECT Count(eeF2.eeFeaturesID)" +
								             "FROM eeFeatures eeF2 INNER JOIN EmployersFeatures EF2 ON " +
								             "eeF2.eeFeaturesID = EF2.eeFeaturesID INNER JOIN " +
								             "eeAdminRoleGroupFeatureMatrix eeARFM2 ON " +
								             "eeF2.eeFeaturesID = eeARFM2.eeFeatureID  INNER JOIN Administration A2 ON " +
								             "eeARFM2.eeAdminRoleGroupID = A2.eeAdminRoleGroupID Where " +
								             "eeARFM2.eeAdminRoleGroupID = " + Str(@AdminRoleGroupID) + " AND " +
								             "A2.AdministrationID = " + Str(@AdminID) + " AND " +
								             "EF2.GroupEmployerID = " + str(@GroupEmpID) + " AND " +
								             "EF2.EmployersID = " + Str(@EmployersID) + " AND eeF2.FeatureBelongToID = 66) = 0 THEN 0 ELSE eeF.eeFeaturesID END" +
	      " ORDER BY EF.FeaturesDisplayOrder"

       exec (@StrSQL)
     End
    Else
      Begin
       set  @StrSQL = "SELECT eeF.eeFeaturesID, eeF.URLLink, EF.EmployersFeaturesName, " +
             "EF.FeaturesDisplayOrder, " +
             "EF.EmployersID, A.AuditLogonID " +
             "FROM eeFeatures eeF INNER JOIN EmployersFeatures EF ON " +
             "eeF.eeFeaturesID = EF.eeFeaturesID INNER JOIN " +
             "eeAdminRoleGroupFeatureMatrix eeARFM ON " +
             "eeF.eeFeaturesID = eeARFM.eeFeatureID  INNER JOIN Administration A ON " +
             "eeARFM.eeAdminRoleGroupID = A.eeAdminRoleGroupID Where " +
             "eeARFM.eeAdminRoleGroupID = " + Str(@AdminRoleGroupID) + " AND " +
             "A.AdministrationID = " + Str(@AdminID) + " AND " +
             "EF.GroupEmployerID = " + str(@GroupEmpID) + " AND " +
             "EF.EmployersID = " + Str(@EmployersID) + " AND eeF.FeatureBelongToID = " + str(@FeatureID) +
             " ORDER BY EF.FeaturesDisplayOrder"
       exec (@StrSQL)
     End

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

