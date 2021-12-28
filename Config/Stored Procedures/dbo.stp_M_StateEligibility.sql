SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_M_StateEligibility    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_StateEligibility]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_StateEligibility]
GO
/****** Object:  Stored Procedure dbo.stp_M_StateEligibility    Script Date: 05/01/2002 3:10:10 PM ******/
Create Procedure stp_M_StateEligibility
	@StateEligibilityID int = Null,
	@eeStatesID int = Null,
	@OptionsID int,
	@EmployersID int,
	@IsConfigured tinyint = 0,
	@EligibilityType tinyint,
	@EmployerKey varchar(30) = NULL,
	@HomeWorkFlag tinyint,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  4/2/2002
	Created By		: Yogesh P
	Description		: This procedure modifies the Data for the StateEligibility

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@StateEligibilityID int 
DECLARE	@eeStatesID int 
DECLARE	@OptionsID int
DECLARE	@EmployersID int
DECLARE	@IsSelected tinyint
DECLARE	@IsNew tinyint
DECLARE	@EligibilityType tinyint
DECLARE	@EmployerKey varchar(30)
DECLARE	@HomeWorkFlag tinyint
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint
DECLARE	@ReturnCode int
DECLARE	@NewID int 

--Set @StateEligibilityID = 3
Set @eeStatesID = 1
Set @OptionsID = 261
Set @EmployersID = 2
Set @IsSelected =1
Set @IsNew = 1
Set @EligibilityType = 3
--Set @mployer
Set @HomeWorkFlag = 0
Set @AuditLogonID =4
Set @CNFServerInfoID = 1
Set @NYFlag = 2

End Test Variable Definition **/
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	If @EligibilityType = 2
		BEGIN
			
				
			If @IsConfigured = 2
				Exec stp_I_EmployersStateOptions	@StateEligibilityID,@EmployersID,@eeStatesID,@OptionsID,@EmployerKey,
									@HomeWorkFlag,@AuditLogonID,@CNFServerInfoID,@NYFlag,
									@ReturnCode Output,@NewID Output
			Else If @IsConfigured = 4
				Exec stp_D_EmployersStateOptions	@StateEligibilityID,@EmployersID,@eeStatesID,@OptionsID,@HomeWorkFlag,
									@CNFServerInfoID,@NYFlag,@ReturnCode Output
			Else If @IsConfigured = 3
				Exec stp_U_EmployersStateOptions	@StateEligibilityID,@EmployersID,@eeStatesID,@OptionsID,@HomeWorkFlag,
									@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@ReturnCode Output
		END
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
