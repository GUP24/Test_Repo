SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.map_Check_UserName    Script Date: 4/5/2002 10:25:33 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_Check_UserName]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_Check_UserName]
GO


/******** File 			- DataOutInterface for COBRA	******** 
 ******** Created By   	- Thuy Bui						******** 
 ******** Date 			- 07/14/2004	 				********/

/*******************************************************************************
Document History

Date		Author			Description

07/14/2004	Thuy Bui		Created
		@RetCode = 	0 -- User Name is a new one
				1 -- User Name already exist

10/08/2004	Nathan Johnson		Modified
		Added an optional param (SSN) to allow us to NOT throw an error when the existing
		UserName already belongs to the person we're checking.
*******************************************************************************/

CREATE PROCEDURE [dbo].[map_Check_UserName](	
						@strUserName 	varchar(50),
						@RetCode 	int 	output,
						@vSSN		varchar(12) 	= ''
						)
AS

SET NOCOUNT ON

/*
	DECLARE @strUserName 	varchar(50),
			@RetCode 		int 		

	SELECT	@strUserName 	= 'NISD#040714',
			@RetCode 		= 0  		
*/

Declare @DB_Inc varchar(20)
Declare @SQL varchar(1000)
Declare @SQL1 nvarchar(1000)
Declare @paramdef nvarchar(1000)
Declare @NCount int


Set @RetCode = 0

Select @DB_Inc = IncCampusDatabaseName from eeDatabaseName

Set @SQL =  '
			SELECT 	@NCount = Count(*) 
			FROM	' + ltrim(@DB_Inc) + '.dbo.Logon 
            WHERE	UserName = ''' + ltrim(@strUserName) + ''''


if @vSSN != '' 
begin
	set @SQL = @SQL + '
		AND LogonID not in (select logonID from persons where SSN = ''' + @vSSN + ''')'
end



Set @SQL1 = N'' + ltrim(@SQL)+''

Set @paramdef = N' @NCount int OutPut'

-- select @SQL1
Exec sp_executesql @SQL1, @paramdef, @NCount Output

if (@NCount > 0)
   	Set @RetCode = 1


RETURN



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

