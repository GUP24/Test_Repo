SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_D_AllStateEligibility    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_AllStateEligibility]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_AllStateEligibility]
GO


/****** Object:  Stored Procedure dbo.stp_D_AllStateEligibility    Script Date: 05/01/2002 3:05:47 PM ******/

Create Procedure stp_D_AllStateEligibility
	@LastZipEligibility tinyint,
	@CurrentZipEligibility tinyint,
	@OptionsID int,
	@EmployersID int,
	@HomeWorkFlag tinyint,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@ReturnCode int Output
WITH ENCRYPTION	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/2/2002
	Created By		: Yogesh P
	Description		: This Procedure deletes all the StateEligibilities for the Option

	Modification Date	:
	Modified By		:
	Description		:
**/
/** Not In Use **/
/** Test Variable Definition
DECLARE	@LastZipEligibility tinyint
DECLARE	@CurrentZipEligibility tinyint
DECLARE	@OptionsID int
DECLARE	@EmployersID int
DECLARE	@HomeWorkFlag tinyint
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 

Set @LastZipEligibility = 3
Set @CurrentZipEligibility = 4
Set @OptionsID = 261
Set @EmployersID = 2
Set @HomeWorkFlag = 0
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

Set @ReturnCode = 1
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output
	
	If (@LastZipEligibility = 2) and (@CurrentZipEligibility IN (0,1)) 
		BEGIN
			If @CampDBName ! = ""
				BEGIN
					if @NYFlag = 0
						Set @TableName = 'EmployersStateOptions'
					else if @NYFlag = 1
						Set @TableName = 'NextYearEmpStateOpts'
					else
						BEGIN
							Set @ReturnCode = -1
							GOTO ReturnResult
						END
					Set @cmd1 = N''+'Select @StateCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
					EmployersID = '+ltrim(@EmployersID)+' and OptionsID = '+ltrim(@OptionsID)+' and HomeWorkFlag = '+ltrim(@HomeWorkFlag)
					Set @paramdef = N' @StateCount int Output '
					Exec sp_executesql @cmd1, @paramdef, @StateCount Output

					If @StateCount < = 0
						BEGIN
							Set @ReturnCode = 2
							GOTO ReturnResult
						END

					Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where EmployersID = '+ltrim(@EmployersID)+' 
					and OptionsID = '+ltrim(@OptionsID)+' 	and HomeWorkFlag = '+ltrim(@HomeWorkFlag)
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction

					GOTO CommitandComplete
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END			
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
Grant Execute on stp_D_AllStateEligibility to configuser
GO
 

