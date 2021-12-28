SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_DynamicColumns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_DynamicColumns]
GO

Create Procedure stp_D_DynamicColumns
	@eeDynamicColumnsID int,
	@EmployersID int,
	@ForViewableFlag tinyint = 0,
	@ForInsertableFlag tinyint = 0,
	@ForUpdateableFlag tinyint = 0,
	@UserTypeFlag tinyint = 0,
	@UserTypeArray varchar(50) = NULL,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  6/23/2002
	Created By			:  Yogesh P
	Description			: This procedure removes the rights of a specific\multiple roles for dynamic configuration
	
	Modification Date	:
	Modified By			:
	Description			:
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)

Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @LenT int
Declare @i int
Declare @Pt int
Declare @In int
Declare @LoopCount int
Declare @ProcessFlag tinyint
Declare @UserFlag tinyint
Declare @RowCount int
Declare @TransactionName varchar(50)
Declare @ColumnCount int, @ConfigStatusID int, @RequiredFlag tinyint
Declare @eeDynamicTablesID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @LoopCount  = 1
Set @LenT = len(@UserTypeArray)
Set @i = 0
Set @Pt = 0
Set @In = 0
Set @TransactionName = object_name(@@ProcID)

BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
		BEGIN TRANSACTION @TransactionName
		
			If @UserTypeFlag is NULL or @UserTypeFlag = 0
				BEGIN
					If len(@UserTypeArray) > 0
						BEGIN
						    Set @ProcessFlag = 2
						    /** This Code returns the no of elements in a string array. It helps 
								to pass information from VB to stored procedure for multiple processing.
								Replace the @T variable with the actual variable and the @In variable
								will return the no of elements in the string seperated by a ,**/
							While @i <= @LenT
								BEGIN
									If @Pt > 0
										Set @Pt  = @Pt + 1
									Set @Pt =  charindex(',',@UserTypeArray,@Pt)
									If @pt <= @LenT
										SET @In = @In + 1
									If @Pt <= 0
										break
									Set @i = @i + 1
								END
						END
				END
			Else
				BEGIN
					Set @ProcessFlag = 1
					Set @In = 1				
				END
				
			Set @i = 1
		
			While @LoopCount <= @In
				BEGIN
					If @ProcessFlag = 1
							Set @UserFlag  = @UserTypeFlag
					Else If @ProcessFlag = 2
						BEGIN
									If @LoopCount > 1
											Set @i = @i + 2
											
									Set @UserFlag = convert(int,substring(@UserTypeArray,@i,1))	
						END

					Set @RowCount = 0
					Set @cmd1 = N''+' Set @RowCount  = Select count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns
												Where eeDynamicColumnsID = '+ltrim(@eeDynamicColumnsID)+' and 
															EmployersID = '+ltrim(@EmployersID)+' and 
															UserTypeFlag = '+ltrim(@UserFlag)
					Set @paramdef = N' @RowCount int Output '
					Exec sp_executesql @cmd1,@paramdef,@RowCount Output
					
					/* Checks No of Records for the DynamicColumnID */
					Set @cmd1 = N''+' Select @ColumnCount = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where EmployersID = '+ltrim(@EmployersID)+' and
					eeDynamicColumnsID = '+ltrim(@eeDynamicColumnsID)
					Set @paramdef = N' @ColumnCount int Output '
					Exec sp_executesql @cmd1,@paramdef,@ColumnCount Output
					
					If @RowCount > 0
						BEGIN
							Set @cmd = 'Delete '+ltrim(@CampDBName)+'.dbo.DynamicColumns
														Where  eeDynamicColumnsID = '+ltrim(@eeDynamicColumnsID)+' and 
																	EmployersID = '+ltrim(@EmployersID)+' and 
																	UserTypeFlag = '+ltrim(@UserFlag)
							Exec (@cmd)
							If @@Error != 0  OR @@RowCount <= 0 
								GOTO RollbackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction
								
							If @ColumnCount = 1
								BEGIN
									/* Gets the ConfigStatus for the Client */
									Set @cmd1 = N''+' Select @ConfigStatusID  = CNFConfigStatusID from CNF_ClientSetupInfo Where CNFClientID = 
									(Select convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+')'
									Set @paramdef = N' @ConfigStatusID int Output '
									Exec sp_executesql @cmd1,@paramdef,@ConfigStatusID Output

									/* Checks the required flag*/
									Set @cmd1 = N''+' Select @RequiredFlag  = RequiredFlag,@eeDynamicTablesID = eeDynamicTablesID  from '+ltrim(@CampDBName)+'.dbo.eeDynamicColumns eed INNER JOIN 
									'+ltrim(@CampDBName)+'.dbo.DynamicColumns dc ON eed.eeDynamicColumnsID = dc.eeDynamicColumnsID Where 
									dc.EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@eeDynamicColumnsID)
									Set @paramdef = N' @RequiredFlag tinyint Output, @eeDynamicTablesID int Output'
									Exec sp_executesql @cmd1,@paramdef,@RequiredFlag Output, @eeDynamicTablesID Output

									If @RequiredFlag = 1
										BEGIN
											Set @cmd = ' Update CNF_ClientSetupInfo Set CNFConfigStatusID = Case '+ltrim(@ConfigStatusID)+' When 2 Then 1 When 3 Then 1 
											When 4 Then Case '+ltrim(@eeDynamicTablesID)+' When 1 Then 3 When 2 Then 2 End Else 1 End Where CNFClientID = (Select 
											convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+')'
											Exec (@cmd)
											If @@Error != 0
												GOTO RollbackTransaction
										END
								END
						END
					Else
						BEGIN
							If @ProcessFlag = 1
								GOTO RollBackTransaction	
						END
						
					Set @LoopCount = @LoopCount + 1
				END
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

RollBackTransaction:
If @@TranCount > 0
	ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
If @@TranCount > 0
	COMMIT TRANSACTION @TransactionName
	Set @ReturnCode = 0
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_D_DynamicColumns to configuser
GO
 
