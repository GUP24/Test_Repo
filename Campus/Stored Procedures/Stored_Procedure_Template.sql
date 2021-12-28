/* Template for Creating Stored Procedure */

if exists (select * from sysobjects where id = object_id(N'[dbo].[PROCEDURE_NAME]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[PROCEDURE_NAME]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.PROCEDURE_NAME
/*Procedure Parameters */

AS

/********************************************************************************
FOR:		[New Employee / Person Coverage..]
CAMPUS VERSION: [4.x]
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

/*

- - 

C O D E

- -

*/


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[PROCEDURE_NAME]  TO [eeCampus]
GO
