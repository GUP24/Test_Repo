SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Create Procedure stage.stp_I_EmployersLocation
	@EmployersLocationID int =  NULL,
	@EmployersID int,
	@Name varchar(50),
	@Address varchar(50),
	@Address2 varchar(50) = NULL,
	@City varchar(40) = NULL,
	@State char(2) = NULL,
	@Zip char(10) =NULL,
	@Country varchar(30) = NULL,
	@Phone char(20) = NULL,
	@Fax varchar(25) = NULL,
	@WebSite varchar(25) = NULL,
	@LocationFlag tinyint = 0,
	@CNFServerInfoID int,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@AdminEmailID varchar(50) = NULL,
	@AdminContactName varchar(50) = NULL,
	@County varchar(50) = NULL,
	@FastAppLocationFlag tinyint = 0,
	@AdminRoleLocAccess varchar(50),
	@ReturnCode int Output,
	@NewID int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/5/2002
	Created By		: Yogesh P
	Description		: This Procedure Inserts record into the EmployersLocation table of Campus

	Modification Date	: 8/11/2005
	Modified By		: yogesh
	Description		: added the FastAppLocationFlag as part of 6.6

	Modification Date	: 8/11/2009
	Modified By		: Subhash
	Description		: Modified to insert data into EmpLocRoleGroupAccess table for admin roles. Rel 9.10 QC# 7755
**/

/** Test Variable Definition
DECLARE	@EmployersLocationID int
DECLARE	@EmployersID int
DECLARE	@Name varchar(50)
DECLARE	@Address varchar(50)
DECLARE	@Address2 varchar(50)
DECLARE	@City varchar(30) 
DECLARE	@State char(2)
DECLARE	@Zip char(10) 
DECLARE	@Country varchar(30)
DECLARE	@Phone char(20) 
DECLARE	@Fax varchar(25) 
DECLARE	@WebSite varchar(25) 
DECLARE	@LocationFlag tinyint 
DECLARE	@CNFServerInfoID int
DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@LogonID int
DECLARE	@ReturnCode int 
DECLARE	@NewID int 

Set @EmployersID =2
Set @Name = "Configure Tested Location"
--Set @Address = "TEST"
--Set @City = "Mountain View"
--Set @State = "CA"
--Set @Zip = "94043"
Set @LocationFlag = 1
Set @AuditLogonID =2
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(4000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(4000)
Declare @paramdef nvarchar(100)
Declare @NewEmployersLocationID int
Declare @NewLocationCount int
Declare @charindex int
Declare @eeAdminRoleGroupID int
Declare @NewEmpLocAdminRoleGroupAccessID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @CampDBName ! = ""
		BEGIN

			Set @cmd = 'Select @NewLocationCount = count(*)  from '+ltrim(@CampDBName)+'.dbo.EmployersLocation  Where EmployersID = '+ltrim(@EmployersID)+'
						and Name = "'+ltrim(@Name)+'"'
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @NewLocationCount  int Output '
			Exec sp_executesql @cmd1, @paramdef, @NewLocationCount Output

			Set @cmd = ""
			Set @paramdef = ""
			Set @cmd1 = ""
			
			If @NewLocationCount  = 0
				BEGIN

					Set @cmd = 'Select @NewEmployersLocationID = isnull(max(EmployersLocationID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.EmployersLocation '
					Set @cmd1 = N''+ltrim(@cmd)+''
					Set @paramdef = N' @NewEmployersLocationID int Output '
					Exec sp_executesql @cmd1, @paramdef, @NewEmployersLocationID Output

					Set @cmd = ""

					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.EmployersLocation
								(EmployersLocationID,EmployersID,Name,Address,Address2,City,State,
								Zip,Country,Phone,Fax,WebSite,LocationFlag,AdminEmailID,AdminContactName,
								County,EmployerKey,AuditLogonID,FastAppLocationFlag)
								Values	('+ltrim(@NewEmployersLocationID)+','+ltrim(@EmployersID)+',
								"'+ltrim(@Name)+'",'+isnull('"'+ltrim(@Address)+'"','"Default Address"')+',
								'+isnull('"'+ltrim(@Address2)+'"',@Str1)+','+isnull('"'+ltrim(@City)+'"','"Default City"')+',
								'+isnull('"'+ltrim(@State)+'"','"XX"')+','+isnull('"'+ltrim(rtrim(@Zip))+'"','"00000"')+',
								'+isnull('"'+ltrim(@Country)+'"','"USA"')+','+isnull('"'+ltrim(@Phone)+'"',@Str1)+',
								'+isnull('"'+ltrim(@Fax)+'"',@Str1)+','+isnull('"'+ltrim(@WebSite)+'"',@Str1)+',
								'+isnull(ltrim(str(@LocationFlag)),0)+','+isnull('"'+ltrim(@AdminEmailID)+'"',@Str1)+',
								'+isnull('"'+ltrim(@AdminContactName)+'"',@Str1)+','+isnull('"'+ltrim(@County)+'"',@Str1)+',
								'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+','+isnull(ltrim(str(@FastAppLocationFlag)),0)+' )'
					--Print @cmd
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction

					If Len(@AdminRoleLocAccess)>0
					begin

						Set @cmd1 = 'Select @NewEmpLocAdminRoleGroupAccessID = isnull(max(EmpLocAdminRoleGroupAccessID),0) from '+ltrim(@CampDBName)+'.dbo.EmpLocAdminRoleGroupAccess '
						Set @paramdef = N' @NewEmpLocAdminRoleGroupAccessID int Output '
						Exec sp_executesql @cmd1, @paramdef, @NewEmpLocAdminRoleGroupAccessID Output

						Set @charindex = charindex('_',@AdminRoleLocAccess)
						While(@charindex > 0 and Len(@AdminRoleLocAccess) > 0)
						begin

							Set @cmd1 = ""
							Set @NewEmpLocAdminRoleGroupAccessID = @NewEmpLocAdminRoleGroupAccessID + 1
							Set @eeAdminRoleGroupID = cast(Left(@AdminRoleLocAccess,@charindex-1) as int)
							Set @AdminRoleLocAccess = Right(@AdminRoleLocAccess, Len(@AdminRoleLocAccess) - @charindex)
							Set @charindex = charindex('_',@AdminRoleLocAccess)

							Set @cmd1 = 'Insert Into '+ltrim(@CampDBName)+'.dbo.EmpLocAdminRoleGroupAccess
										(EmpLocAdminRoleGroupAccessID, EmployersLocationID, eeAdminRoleGroupID, EmployersID, AuditLogonID)
										Values ('+ltrim(@NewEmpLocAdminRoleGroupAccessID)+','+ltrim(@NewEmployersLocationID)+','+ltrim(@eeAdminRoleGroupID)+',
										'+ltrim(@EmployersID)+','+ltrim(@AuditLogonID)+')'

							Exec(@cmd1)
							If @@Error != 0  OR @@RowCount <= 0 
								GOTO RollbackTransaction
							If (@cmd1 is Null) OR (@cmd1 = "")
								GOTO RollbackTransaction
						end

						--Last roleID
						Set @cmd1 = ""
						Set @NewEmpLocAdminRoleGroupAccessID = @NewEmpLocAdminRoleGroupAccessID + 1
						Set @eeAdminRoleGroupID = cast(@AdminRoleLocAccess as int)
						Set @cmd1 = 'Insert Into '+ltrim(@CampDBName)+'.dbo.EmpLocAdminRoleGroupAccess
									(EmpLocAdminRoleGroupAccessID, EmployersLocationID, eeAdminRoleGroupID, EmployersID, AuditLogonID)
									Values ('+ltrim(@NewEmpLocAdminRoleGroupAccessID)+','+ltrim(@NewEmployersLocationID)+','+ltrim(@eeAdminRoleGroupID)+',
									'+ltrim(@EmployersID)+','+ltrim(@AuditLogonID)+')'

						Exec(@cmd1)
						If @@Error != 0  OR @@RowCount <= 0 
							GOTO RollbackTransaction
						If (@cmd1 is Null) OR (@cmd1 = "")
							GOTO RollbackTransaction

					end

					Goto CommitandComplete
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
					GOTO ReturnResult
				END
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
	Set @NewID = @NewEmployersLocationID
ReturnResult:
	--SELECT @ReturnCode
	--Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 
