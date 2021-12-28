
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_DependentByX]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_DependentByX]
GO

SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		DependentByX
CAMPUS VERSION: 4.5
DATE CREATED:	07/19/2002
AUTHOR: 	Subhash Darisipudi
DESCRIPTION	Will return all information about dependent based on ID supplied.
		Used in plugin interface not for regular Campus Logic.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________

********************************************************************************/

CREATE PROCEDURE dbo.stp_DependentByX
(
	@strValue varchar(150),
	@intColumnCode int
)
WITH ENCRYPTION
AS

declare @cmd varchar(8000)

/*
Column Code:
1 for MapperID

*/

set @cmd = 'SELECT * FROM Dependents WHERE '

if @intColumnCode = 1
	set @cmd = @cmd + 'MapperID = "' + @strValue + '"'

exec(@cmd)

        
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_DependentByX]  TO [eeCampus]
GO