SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_M_EmployersLocationOptions    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_EmployersLocationOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_EmployersLocationOptions]
GO
/****** Object:  Stored Procedure dbo.stp_M_EmployersLocationOptions    Script Date: 05/01/2002 3:10:10 PM ******/
Create Procedure stp_M_EmployersLocationOptions
		@EmployersLocationID int,
		@OptionsID int,
		@EmployerKey varchar(30) = Null,
		@IsSelected tinyint = 0,
		@IsNew tinyint = 0,
		@AuditLogonID int,
		@ForDelete tinyint = 0,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@EmployersID int ,
		@ReturnCode int Output
WITH ENCRYPTION		
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/2/2002
	Created By		: Yogesh P
	Description		: This Procedure modifes the data for the LocationOptions

	Modification Date	: 1/8/2003
	Modified By		: Yogesh P
	Description		: EmployersID added as an Additional parameter
**/

/** Test Variable Definition
DECLARE	@EmployersLocationID int
DECLARE	@OptionsID int
DECLARE	@EmployerKey varchar(30) 
DECLARE	@IsSelected tinyint 
DECLARE	@IsNew tinyint 
DECLARE	@AuditLogonID int
DECLARE	@ForDelete tinyint 
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int

Set @EmployersLocationID = 6
Set @OptionsID = 261
Set @EmployerKey = "Tested"
Set @IsSelected =0
Set @IsNew = 0
Set @AuditLogonID = 3333
Set @ForDelete = 1
Set @CNFServerInfoID = 1
Set @NYFlag = 2


End Test Variable Definition **/

BEGIN

	If @IsSelected = 1and @IsNew = 1  and @ForDelete = 0
		Exec stp_I_EmployersLocationOptions 	@EmployersLocationID ,@OptionsID ,@EmployerKey ,
								@AuditLogonID ,@CNFServerInfoID,@NYFlag,@EmployersID,@ReturnCode Output
	Else If @IsSelected = 1 and @IsNew = 0 and @ForDelete  = 0
		Exec stp_U_EmployersLocationOptions 	@EmployersLocationID ,@OptionsID ,@EmployerKey ,
								@AuditLogonID ,@CNFServerInfoID,@NYFlag,@EmployersID,@ReturnCode Output
	Else If @IsSelected = 0 and @IsNew = 0 and @ForDelete = 1
		Exec stp_D_EmployersLocationOptions 	@EmployersLocationID ,@OptionsID,@CNFServerInfoID,@NYFlag,@EmployersID,@ReturnCode Output

--	Select @ReturnCode		
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_M_EmployersLocationOptions to configuser
GO
 

