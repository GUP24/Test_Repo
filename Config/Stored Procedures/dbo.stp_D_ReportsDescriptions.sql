SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_D_ReportsDescriptions    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_ReportsDescriptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_ReportsDescriptions]
GO


/****** Object:  Stored Procedure dbo.stp_D_ReportsDescriptions    Script Date: 05/01/2002 3:05:48 PM ******/

Create Procedure stp_D_ReportsDescriptions
	@ReportsID int,
	@EmployersID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/31/2002
	Created By		: YOGESH P
	Description		: This Procedure deletes a particular report.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @ReportsID int
Declare @EmployersID int
Declare @CNFServerInfoID int
Declare @ReturnCode int

Set @ReportsID = 34
Set @EmployersID=  2
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @CustomFlag tinyint

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			Set @cmd = 'Select @CustomFlag = ReportGenericSpecificFlag from '+ltrim(@CampDBName)+'.dbo.Reports Where
						ReportsID = '+ltrim(@ReportsID)+' and ReportSpecificEmployerID = '+ltrim(@EmployersID)
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @CustomFlag tinyint Output'
			Exec sp_executesql @cmd1,@paramdef,@CustomFlag Output

			Set @cmd = ""
			Set @paramdef = ""
			Set @cmd1 = ""

			Set XACT_ABORT ON
			BEGIN TRANSACTION
			If @CustomFlag = 1
				BEGIN
					Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.ReportsParameters Where ReportsID = '+ltrim(@ReportsID)

					Exec (@cmd)
					If @@Error != 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
		
					Set @cmd = ""

					Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.SubReports Where ReportsID = '+ltrim(@ReportsID)
					Exec (@cmd)

					If @@Error != 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
		
					Set @cmd = ""
				END			


				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.ReportsDescAdministrator Where ReportsID = '+ltrim(@ReportsID)+' 
										and EmployersID = '+ltrim(@EmployersID)
				Exec (@cmd)

				If @@Error != 0 OR @@RowCount <= 0
					GOTO RollbackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction
				
				Set @cmd = ""

				Set @cmd = 'DELETE from '+ltrim(@CampDBName)+'.dbo.ReportsDescriptions Where
							ReportsID = '+ltrim(@ReportsID)+' and EmployersID = '+ltrim(@EmployersID)

				Exec (@cmd)

				If @@Error != 0 OR @@RowCount <= 0
					GOTO RollbackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction
				
				Set @cmd = ""
			
				If @CustomFlag = 1
					BEGIN	
						Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.Reports Where ReportsID = '+ltrim(@ReportsID)+'
								and ReportSpecificEmployerID = '+ltrim(@EmployersID)
						Exec (@cmd)

						If @@Error != 0 OR @@RowCount <= 0
							GOTO RollbackTransaction
						If (@cmd is Null) OR (@cmd = "")
							GOTO RollbackTransaction
					END
	
				GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

	RollBackTransaction:
		If @@TranCount > 0
			ROLLBACK TRANSACTION
		Set @ReturnCode = 1
		Goto ReturnResult

	CommitandComplete:
		If @@TranCount > 0
			COMMIT TRANSACTION
		Set @ReturnCode = 0
		GOTO ReturnResult

	ReturnResult:
--	Select @ReturnCode
END	




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

