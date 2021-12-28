SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].stp_M_EmployerUserPassword]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_EmployerUserPassword]
GO
Create Procedure stp_M_EmployerUserPassword
	@UserPasswordString varchar(1000),
	@EmployersID int,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/28/2002
	Created By			: Yogesh P
	Description			: This Procedure configures the custom UserName \Password  generation logic for Campus

	Modification Date	:
	Modified By		:
	Description		:
**/
/** The UserPasswordString will pass an Array delimited(using ;) string. The Stirng  will contain the following elements
			0 -- UserPasswordFlag
			1 -- eeUserPasswordID
			2 -- ProcessFlag
			3 -- For AddNew\Update\Delete or No Operation
			**/
/** Test Variable Definition
Declare	@UserPasswordString varchar(1000)
Declare	@EmployersID int
Declare	@AuditLogonID int
Declare	@CNFServerInfoID int
Declare	@ReturnCode int 

Set @UserPasswordString =  '0,3,1,2;0,1,2,2;1,2,3,2;1,1,4,2'
Set @EmployersID = 6
Set @AuditLogonID = 31
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50), @cmd varchar(2000), @Str1 varchar(50), @cmd1 nvarchar(500), @paramdef nvarchar(100)
Declare @T varchar(1000), @t1 varchar(1000), @LenT int, @i int,@i1 int, @Pt int, @StrProcessFlag int
Declare @CommaLenT int, @Commai int, @Commai1 int,@CommaPt int,@CommaProcessFlag int,@CommaT varchar(1000)
Declare @FieldProcessFlag tinyint
Declare @UserPasswordFlag tinyint
Declare @UserPasswordID int
Declare @IsConfigured int
Declare @NewEmpPwdID int, @UserPwdCount int
Declare @LoopID int
Set @LenT = len(@UserPasswordString)
Set @i = 0
Set @Pt = 0
Set @Str1 = 'Null'
Set @ReturnCode = 1
--Select @LenT
Set @LoopID = 0
BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output
	BEGIN TRANSACTION UserPasswordConfig
			While @i <= @LenT
				BEGIN
					Set @Pt = CharIndex(';',@UserPasswordString,@i)
					Select @i1 = Case @i When  0 then 1 Else @i End
					If @Pt = 0 
						GOTO Loop
--					sELECT @pT
	--				sELECT @pT-@I1
					Set @CommaT =  Substring(@UserPasswordString,@i1, @Pt-@i1)
		--			Select @CommaT
					GOTO Increment
			Loop:
					Set @CommaT=  Substring(@UserPasswordString,@Pt+ 1 , len(@UserPasswordString))
			Increment:
					Set @CommaLenT = len(@CommaT)
					Set @Commai = 0
					Set @Commai1 = 0
					Set @CommaPt = 0
					Set @FieldProcessFlag  = 0
					Set @UserPasswordFlag = 0
					Set @UserPasswordID = 0
					Set @IsConfigured = 0
					Set @CommaProcessFlag = 0
					While @Commai <= @CommaLenT
						BEGIN
							Set @CommaPt = CharIndex(',',@CommaT,@Commai)
							Select @Commai1 = Case @Commai When  0 then 1 Else @Commai End
							Set @t1 =  Substring(@CommaT,@Commai1, @CommaPt-@Commai1)
							GOTO CommaIncrement
					CommaLoop:
							Set @t1=  Substring(@CommaT,@CommaPt+ 1 , len(@CommaT))
					CommaIncrement:
							If @FieldProcessFlag = 0
								Set @UserPasswordFlag  = convert(int,@t1)
							Else If @FieldProcessFlag = 1
								Set @UserPasswordID  = convert(int,@t1)
							Else If @FieldProcessFlag = 2
								Set @IsConfigured  = convert(int,@t1)
							Set @FieldProcessFlag = @FieldProcessFlag + 1		
							If @CommaProcessFlag = 1
								Break
							Set @Commai =  @CommaPt + 1

							If Charindex(',',@CommaT,@Commai) = 0
								BEGIN
									Set @CommaProcessFlag = 1
									GOTO CommaLoop
								END
						END
--						Select @UserPasswordFlag
	--					Select @UserPasswordID
		--				Select @ProcessFlag
			--			Select @IsConfigured

						If @IsConfigured = 2
							BEGIN
								Set @UserPwdCount = 0
								Set @NewEmpPwdID = 0
								Set @cmd1 = N''+' Select @UserPwdCount   = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployerUserPassword Where EmployersID = '+ltrim(@EmployersID)+' and UserPasswordID = '+ltrim(@UserPasswordID)+'
											and UserPasswordFlag = '+ltrim(@UserPasswordFlag)+''
								Set @paramdef = N' @UserPwdCount int Output'
								Exec sp_executesql @cmd1, @paramdef, @UserPwdCount Output
								
								Set @cmd1 = ""
								Set @paramdef = ""
								If @LoopID  = 0
									BEGIN
										Set @cmd1 = N''+' Select @NewEmpPwdID =  isnull(max(EmployerUserPwdID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.EmployerUserPassword '+''
										Set @paramdef = N' @NewEmpPwdID int Output '
										Exec sp_executesql @cmd1,@paramdef,@NewEmpPwdID Output
										Set @LoopID  = @NewEmpPwdID
									END
								Else
									BEGIN
										Set @NewEmpPwdID = @LoopID + 1
										Set @LoopID  = @NewEmpPwdID										
									END
								
								Set @cmd1 = ""
								Set @paramdef = ""
--								Select @NewEmpPwdID
								If @UserPwdCount  = 0
									BEGIN
										Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.EmployerUserPassword(EmployerUserPwdID,EmployersID,UserPasswordID,UserPasswordFlag,AuditLogonID)
													Values ('+ltrim(@NewEmpPwdID)+','+ltrim(@EmployersID)+','+ltrim(@UserPasswordID)+','+ltrim(@UserPasswordFlag)+','+ltrim(@AuditLogonID)+' )'
										Exec (@cmd)
										If @@Error != 0  OR @@RowCount <= 0 
											GOTO RollbackTransaction
										If (@cmd is Null) OR (@cmd = "")
											GOTO RollbackTransaction
									END
								END
 							Else If @IsConfigured = 3
								BEGIN
									Set @NewEmpPwdID = 0
									Set @cmd1 = N''+' Select @NewEmpPwdID = EmployerUserPwdID from '+ltrim(@CampDBName)+'.dbo.EmployerUserPassword Where EmployersID = '+ltrim(@EmployersID)+' and
																	UserPasswordFlag = '+ltrim(@UserPasswordFlag)
									Set @paramdef = N' @NewEmpPwdID int Output '
									Exec sp_executesql @cmd1, @paramdef, @NewEmpPwdID Output
									
									If @NewEmpPwdID > 0
										BEGIN
											Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.EmployerUserPassword
																		Set UserPassword = '+ltrim(@UserPasswordID)+'
																		Where EmployerUserPwdID = '+ltrim(@NewEmpPwdID)
											Exec (@cmd)
											If @@Error != 0  OR @@RowCount <= 0 
												GOTO RollbackTransaction
											If (@cmd is Null) OR (@cmd = "")
												GOTO RollbackTransaction
										END
									END
								Else If @IsConfigured = 4
									BEGIN
									Set @NewEmpPwdID = 0
									Set @cmd1 = N''+' Select @NewEmpPwdID = EmployerUserPwdID from '+ltrim(@CampDBName)+'.dbo.EmployerUserPassword Where EmployersID = '+ltrim(@EmployersID)+' and
																	UserPasswordFlag = '+ltrim(@UserPasswordFlag)+' and UserPasswordID = '+ltrim(@UserPasswordID)+''
									Set @paramdef = N' @NewEmpPwdID int Output '
									Exec sp_executesql @cmd1, @paramdef, @NewEmpPwdID Output
									
									If @NewEmpPwdID > 0
										BEGIN
											Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployerUserPassword	Where EmployerUserPwdID = '+ltrim(@NewEmpPwdID)
											Exec (@cmd)
											If @@Error != 0  OR @@RowCount <= 0 
												GOTO RollbackTransaction
											If (@cmd is Null) OR (@cmd = "")
												GOTO RollbackTransaction
										END
									END
															
					If @StrProcessFlag = 1
						Break
					Set @i =  @Pt + 1
					If Charindex(';',@UserPasswordString,@i) = 0
						BEGIN
							Set @StrProcessFlag = 1
							GOTO Loop
						END
				END
			Goto CommitandComplete

RollBackTransaction:
If @@TranCount > 0
	ROLLBACK TRANSACTION UserPasswordConfig
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
If @@TranCount > 0
	COMMIT TRANSACTION UserPasswordConfig
	Set @ReturnCode = 0
ReturnResult:
--Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO     
       
