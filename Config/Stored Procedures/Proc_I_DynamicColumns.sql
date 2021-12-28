SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_DynamicColumns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_DynamicColumns]
GO
Create Procedure stp_I_DynamicColumns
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
	Creation Date 		: 6/21/2002
	Created By			: Yogesh P
	Description			: This procedure inserts the dynamic configuration for the Employer in the campus database

	Modification Date	: 6/23/2002
	Modified By			: Yogesh P
	Description			: This code has been modified to handle the string array element structure.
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
Declare @ConfigDBName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @LoopCount  = 1
Set @LenT = len(@UserTypeArray)
Set @i = 0
Set @Pt = 0
Set @In = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output
	Exec stp_S_ConfigDatabaseName @CNFServerInfoID, @ConfigDBName output
	
	If @CampDBName ! = ""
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
					Set @RowCount  = 0
					Set @cmd1 = N''+' Select @RowCount =  Count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns 
												Where eeDynamicColumnsID = '+ltrim(@eeDynamicColumnsID)+' and 
															EmployersID = '+ltrim(@EmployersID)+' and
															UserTypeFlag = '+ltrim(@UserFlag)
					Set @paramdef = N' @RowCount int Output '
					Exec sp_executesql @cmd1,@paramdef,@RowCount Output
					
					If @RowCount  =	0 
						BEGIN
							Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.DynamicColumns
												(eeDynamicColumnsID,EmployersID,Caption,ColumnOrder,eeTableID,ForViewableFlag,ForInsertableFlag,
												ForUpdateableFlag,UserTypeFlag,ValidatedByASP,EmployerKey,AuditLogonID)
												Select CNFeeDynamicColumnsID,CNFEmployersID,CNFCaption,CNFColumnOrder,CNFeeTableID,
												'+isnull(ltrim(str(@ForViewableFlag)),0)+','+isnull(ltrim(str(@ForInsertableFlag)),0)+',
												'+isnull(ltrim(str(@ForUpdateableFlag)),0)+','+isnull(ltrim(str(@UserFlag)),0)+',CNFValidatedByASP,
												CNFEmployerKey,'+ltrim(@AuditLogonID)+'  from '+ltrim(@ConfigDBName)+'.dbo.CNF_DynamicColumns Where 
												CNFeeDynamicColumnsID = '+ltrim(@eeDynamicColumnsID)+' and CNFEmployersID = '+ltrim(@EmployersID)
							Exec (@cmd)
							If @@Error != 0  OR @@RowCount <= 0 
								GOTO RollbackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction
						END
					Else
						BEGIN
							If @ProcessFlag = 1
								GOTO RollBackTransaction
						END
						
					Set @LoopCount = @LoopCount + 1
				END
				
					/**  End Here**/
			Goto CommitandComplete

		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END
		
RollBackTransaction:
Set @ReturnCode = 1
Goto ReturnResult
CommitandComplete:
Set @ReturnCode = 0

ReturnResult:
END	

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO     
Grant Execute on stp_I_DynamicColumns to configuser
GO
 
