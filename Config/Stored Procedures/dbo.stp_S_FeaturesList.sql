SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_FeaturesList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_FeaturesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_FeaturesList]
GO


/****** Object:  Stored Procedure dbo.stp_S_FeaturesList    Script Date: 05/01/2002 3:08:18 PM ******/

Create Procedure stp_S_FeaturesList
	@LogonID int,
	@CNFFunctionalityID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 03/04/2002
	Created By		: Yogesh P
	Description		: This Procedure returns s list of Features defined for the specific function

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
SET NOCOUNT ON
		Select 	rf.CNFFeatureID, 
			f.CNFFeatureName,
			f.CNFFeatureDetailDesc,
			f.CNFURLPageName,
			f.CNFStepInformationID,
			f.CNFDisplayOrder,
			f.CNFAvailabilityFlag
			from CNF_RoleFeatures_SYS rf  INNER JOIN  CNF_Features_SYS f ON rf.CNFFeatureID = f.CNFFeatureID 
			Where f.CNFStepInformationID  IN (Select CNFStepInformationID from CNF_StepInformation_SYS  Where CNFFunctionalityID = @CNFFunctionalityID)
			and rf.CNFRolesID = (Select CNFRolesID from CNF_LogonRoles Where CNFLogonID = @LogonID)
			Order By f.CNFDisplayOrder



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

