SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_Skip_Header_Flag    Script Date: 4/5/2002 10:25:44 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_Skip_Header_Flag]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_Skip_Header_Flag]
GO


CREATE PROCEDURE [dbo].[sp_get_Skip_Header_Flag]
	@intmapEmployersID	INT,
	@intmapJobID 		INT,
    @iflagSkipHeader 	INT OUTPUT

/******************************************************************
Purpose :   This procedure will let the BALoadData.DLL know to skip the header of the input file or not

Inputs  :	@intmapEmployersID	Employer ID
			@intmapJobID		Job ID

Returns :   @iflagSkipHeader:	0 == No, 1 == Yes

Authors :	Thuy Bui	Created		08/26/2005
*******************************************************************/

AS

-- Declare and initialize a variable to hold @@ERROR.
DECLARE @ErrorSave INT
SET @ErrorSave = 0

DECLARE @varSPMapperData	varchar(255)
EXEC	sp_mapGetDBRegValue @intmapEmployersID, @intmapJobID, 'SkipHeader', @varSPMapperData OUTPUT


-- Save any nonzero @@ERROR value.
IF (@@ERROR <> 0)
   SET @ErrorSave = @@ERROR


-- Set a value in the output parameter.
SELECT 	@iflagSkipHeader = ISNULL(@varSPMapperData, 0)


-- Returns 0 if neither SELECT statement had
-- an error; otherwise, returns the last error.
RETURN @ErrorSave
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

