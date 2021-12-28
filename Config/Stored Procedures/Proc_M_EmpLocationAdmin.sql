SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_EmpLocationAdmin]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_EmpLocationAdmin]
GO
Create Procedure stp_M_EmpLocationAdmin
	@AdminLocationString varchar(6000),
	@AdministrationID int,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/1/2002
	Created By			: Yogesh P
	Description			: This procedure works on the Admin Location Link 

	Modification Date	:
	Modified By			:
	Description			:
**/
/** The Administration to Location link is passed the String Array seperated by the ; character. Also each row information is seperated by the , operator.**/

/** Test Variable Definition
DECLARE	@AdminLocationString varchar(2000)
DECLARE	@AdministrationID int
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int 

Set @AdministrationID = 205
Set @AuditLogonID = 3
Set @CNFServerInfoID = 1
Set @AdminLocationString = "6,59,2;6,60,2;6,61,2;6,62,2"
End Test Variable Definition **/
Declare @CampDBName varchar(50), @cmd varchar(2000), @Str1 varchar(50), @cmd1 nvarchar(500), @paramdef nvarchar(100)
Declare @T varchar(1000), @t1 varchar(1000), @LenT int, @i int,@i1 int, @Pt int, @StrProcessFlag int
Declare @CommaLenT int, @Commai int, @Commai1 int,@CommaPt int,@CommaProcessFlag int,@CommaT varchar(1000)
Declare @FieldProcessFlag tinyint
Declare @EmpLocationID int, @EmployersID int,@NewEmpLocAdminID int,@IsConfigured int
Declare @AdminLocCount int
Declare @RowCount int, @ConfigStatusID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @LenT = len(@AdminLocationString)
Set @i = 0
Set @Pt = 0

BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output
--	BEGIN TRANSACTION AdminLocationLink
			While @i <= @LenT
				BEGIN
					Set @Pt = CharIndex(';',@AdminLocationString,@i)
					Select @i1 = Case @i When  0 then 1 Else @i End
					If @Pt = 0
						GOTO OneLoop
					Set @CommaT =  Substring(@AdminLocationString,@i1, @Pt-@i1)
					GOTO Increment
			Loop:
					Set @CommaT=  Substring(@AdminLocationString,@Pt+ 1 , len(@AdminLocationString))
			Increment:
					Set @CommaLenT = len(@CommaT)
					Set @Commai = 0
					Set @Commai1 = 0
					Set @CommaPt = 0
					Set @FieldProcessFlag  = 0
					Set @EmployersID = 0
					Set @EmpLocationID = 0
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
								Set @EmployersID  = convert(int,@t1)
							Else If @FieldProcessFlag = 1
								Set @EmpLocationID  = convert(int,@t1)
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

						Set @cmd1 = ""
						Set @paramdef = ""
						Set @cmd = ""
						If (@EmployersID is NOT NULL	OR @EmployersID != 0) AND (@EmpLocationID is Not Null  OR @EmpLocationID !=  0 )
							BEGIN
								Set @cmd1 = N''+' Select @AdminLocCount = count(*) from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin 
										Where EmployersID = '+ltrim(@EmployersID)+' and EmployersLocationID = '+ltrim(@EmpLocationID)+' and
										AdministrationID = '+ltrim(@AdministrationID)
								Set @paramdef = N' @AdminLocCount int Output '
								Exec sp_executesql @cmd1, @paramdef, @AdminLocCount Output
							
								Set @paramdef = ""
								Set @cmd1 = ""
								If @IsConfigured = 2
									BEGIN
											If @AdminLocCount  = 0
													BEGIN
														Set @NewEmpLocAdminID = 0
														Set @cmd1 = N''+' Select @NewEmpLocAdminID  = isnull(max(EmpLocationAdminID),0) + 1 from  '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin'			
														Set @paramdef =N' @NewEmpLocAdminID int Output '
														Exec sp_executesql @cmd1,@paramdef,@NewEmpLocAdminID Output

														If @NewEmpLocAdminID > 0
															Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin (EmpLocationAdminID,EmployersLocationID,AdministrationID,EmployersID,
																AuditLogonID) Values ('+ltrim(@NewEmpLocAdminID)+','+ltrim(@EmpLocationID)+','+ltrim(@AdministrationID)+','+ltrim(@EmployersID)+','+ltrim(@AuditLogonID)+')' 
													END
									END
								Else If @IsConfigured = 4
											BEGIN
												If @AdminLocCount > 0
													BEGIN
														Set  @cmd1 = N''+' Select @RowCount = count(*) from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin Where EmployersID = '+ltrim(@EmployersID)
														Set @paramdef = N' @RowCount int Output '
														Exec sp_executesql @cmd1,@paramdef,@RowCount Output
														
														Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin Where EmployersID = '+ltrim(@EmployersID)+' and AdministrationID = '+ltrim(@AdministrationID)+'
															and EmployersLocationID = '+ltrim(@EmpLocationID)
													END
											END
								
								If len(@cmd) > 0
									BEGIN
											Exec (@cmd)
											If @@Error != 0  OR @@RowCount <= 0 
												GOTO RollbackTransaction
											If (@cmd is Null) OR (@cmd = "")
												GOTO RollbackTransaction
											
											If @IsConfigured = 4 and @RowCount  = 1
												BEGIN
													Set @cmd1 = N''+' Select @ConfigStatusID = CNFConfigStatusID from CNF_ClientSetupInfo Where CNFClientID  = (Select 
													convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+')'
													Set @paramdef = N' @ConfigStatusID int Output '
													Exec sp_executesql @cmd1,@paramdef,@ConfigStatusID Output
													
													Set @cmd = ' Update CNF_ClientSetupInfo Set CNFConfigStatusID = Case '+ltrim(@ConfigStatusID)+' When 2 Then 1
													When 3 Then 3 When 4 Then 3 Else 1 End Where CNFClientID = (Select convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers
													Where EmployersID = '+ltrim(@EmployersID)+')'
													Exec (@cmd)
												END
									END
							END		
					If @StrProcessFlag = 1
						Break
					Set @i =  @Pt + 1
				OneLoop:
					If Charindex(';',@AdminLocationString,@i) = 0
						BEGIN
							Set @StrProcessFlag = 1
							GOTO Loop
						END
				END
			Goto CommitandComplete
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
Grant Execute on stp_M_EmpLocationAdmin to configuser
GO
 

      
								
												
