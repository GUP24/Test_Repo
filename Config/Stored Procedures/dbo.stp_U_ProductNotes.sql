SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_U_ProductNotes    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_ProductNotes]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_ProductNotes]
GO


/****** Object:  Stored Procedure dbo.stp_U_ProductNotes    Script Date: 05/01/2002 3:09:18 PM ******/

Create Procedure stp_U_ProductNotes
	@ProductsID int,
	@NoteNum int,
	@EmployersID int,
	@ProductNotes varchar(8000) = Null,
	@AuditLogonID int,
	@EmployerKey varchar(30) = Null,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/15/2002
	Created By		: Yogesh P
	Description		: This Procdure updates the CY and\or NY Product Notes

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

DECLARE	@ProductsID int
DECLARE	@NoteNum int 
DECLARE	@EmployersID int
DECLARE	@ProductNotes varchar(8000) 
DECLARE	@AuditLogonID int
DECLARE	@EmployerKey varchar(30)
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 
DECLARE	@NewID int

Set @ProductsID = 108
Set @EmployersID = 2
Set @NoteNum = 2
Set @ProductNotes = "Testing Product Notes-cOMPLETE"
Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 0

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @ProcessFlag tinyint
Declare @NYCount int
Declare @i int
Declare @j int
Declare @TableName varchar(50)
Declare @RetVal int
Declare @NewNoteNum int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @ProcessFlag = 0

Set @i = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag IN (0,1)
				Set @j = 1
			Else if @NYFlag = 2
				Set @j = 2
					
--					Select @i
--					Select @j
			Set XACT_ABORT ON
			BEGIN TRANSACTION	

			While @i <= @j
				BEGIN
					if @NYFlag IN (0,2)
						BEGIN
							if @i = 1
								BEGIN
--									Select 'TableName SELECTED'
									Set @TableName = 'ProductNotes'
								END
							else if @i = 2
								BEGIN
	--								Select 'I am Here'
									Set @cmd = 'Select @NYCount = count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProductNotes Where
												ProductsID = '+ltrim(@ProductsID)+' and NoteNum = '+ltrim(@NoteNum)
									Set @cmd1 = N''+ltrim(@cmd)+''
									Set @paramdef = N' @NYCount int Output '
									Exec sp_executesql @cmd1,@paramdef,@NYCount Output
											
--									Select @NYProductCount
									If (@NYCount is NULL) OR (@NYCount = 0)
										BEGIN
											Exec stp_I_ProductNotes	@ProductsID,@NoteNum,@EmployersID,@ProductNotes,
															@AuditLogonID,@EmployerKey,@CNFServerInfoID,1,@RetVal Output,@NewNoteNum Output

--											Select @RetVal
--											Select @NewProductsID
											If @RetVal = 0 and (@NewNoteNum = @NoteNum)
												GOTO CommitandComplete
											Else
												GOTO RollbackTransaction
										END
									Else
										Set @TableName = 'NextYearProductNotes'
								END
	
							Set @cmd = ""
							Set @paramdef = ""
							Set @cmd1 = ""
						END
					Else if @NYFlag = 1
						Set @TableName = 'NextYearProductNotes'
						
--							Select 'Loop Entry '
--							Select @TableName

				
					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
							Set	ProductNotes = "'+ltrim(@ProductNotes)+'",
								EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
								AuditLogonID = '+ltrim(@AuditLogonID)+'
							Where	 ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' and
								NoteNum = '+ltrim(@NoteNum)

					Exec (@cmd)
					If @@Error != 0 OR @@RowCount <= 0
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
						
					Set @i = @i + 1		
				END
				GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

	RollBackTransaction:
		IF @@Trancount > 0
			ROLLBACK TRANSACTION
		Set @ReturnCode = 1
		Goto ReturnResult

	CommitandComplete:
		IF @@Trancount > 0
			COMMIT TRANSACTION
		Set @ReturnCode = 0
		GOTO ReturnResult

	ReturnResult:
	Set XACT_ABORT OFF
--	Select @ReturnCode
END	




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

