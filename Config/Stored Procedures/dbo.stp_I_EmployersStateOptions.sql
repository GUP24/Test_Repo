SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_EmployersStateOptions    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_EmployersStateOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_EmployersStateOptions]
GO
/****** Object:  Stored Procedure dbo.stp_I_EmployersStateOptions    Script Date: 05/01/2002 3:06:56 PM ******/
Create Procedure stp_I_EmployersStateOptions
		@EmployersStateOptionsID int = Null,
		@EmployersID int,
		@eeStatesID int,
		@OptionsID int,
		@EmployerKey varchar(30) = Null,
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
	Created By			: Yogesh P
	Description			: This Procedure inserts a State Eligibility in for Employer specs

	Modification Date	:
	Modified By			:
	Description			:
**/

/** Test Variable Definition
DECLARE	@EmployersStateOptionsID int 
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
Set @eeStatesID = 2
Set @OptionsID = 261
Set @EmployersID = 2
Set @IsSelected =0
Set @IsNew = 0
Set @EligibilityType = 3
--Set @mployer
Set @HomeWorkFlag = 0
Set @AuditLogonID =3333
Set @CNFServerInfoID = 1
Set @NYFlag = 2

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TableName varchar(50)
Declare @StateCount int
Declare @NewStateOptionsID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'EmployersStateOptions'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearEmpStateOpts'
			Else 
				BEGIN
					Set @ReturnCode = -1
					Set @NYFlag = 0
					GOTO ReturnResult
				END
				
			Set @cmd1 = N''+'Select @StateCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
							eeStatesID = '+ltrim(@eeStatesID)+' and EmployersID = '+ltrim(@EmployersID)+' and OptionsID = '+ltrim(@OptionsID)+' 
							and HomeWorkFlag = '+ltrim(@HomeWorkFlag)
			Set @paramdef = N' @StateCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @StateCount Output

			If @StateCount > 0
				BEGIN
					Set @ReturnCode = 2
					Set @NewID = 0
					GOTO ReturnResult
				END

			Set @cmd1 = N''+'select @NewStateOptionsID = max(MaxID) from (select isnull(max(EmployersStatesOptionsID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.EmployersStateOptions
				union select isnull(max(EmployersStatesOptionsID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearEmpStateOpts) As MaxIDs'
			Set @paramdef = N' @NewStateOptionsID int Output '
			Exec sp_executesql @cmd1,@paramdef,@NewStateOptionsID Output

			If @NewStateOptionsID is NULL
				Set @NewStateOptionsID = 1

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				(EmployersStatesOptionsID,EmployersID,eeStatesID,OptionsID,
				EmployerKey,HomeWorkFlag,AuditLogonID)
				Values	('+ltrim(@NewStateOptionsID)+','+ltrim(@EmployersID)+','+ltrim(@eeStatesID)+',
				'+ltrim(@OptionsID)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@HomeWorkFlag)+',
				'+ltrim(@AuditLogonID)+' )'
			--print @cmd
			Exec (@cmd)
			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

				Goto CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END	

RollBackTransaction:
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	Set @NewID = @NewStateOptionsID
	GOTO ReturnResult
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_EmployersStateOptions to configuser
GO
 
