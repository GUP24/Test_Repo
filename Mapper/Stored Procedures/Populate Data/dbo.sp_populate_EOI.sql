SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_populate_EOI    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_populate_EOI]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_populate_EOI]
GO

CREATE PROCEDURE [dbo].[sp_populate_EOI]
	@iEmpID	int,
	@iJobId	int,
	@iDemo	int = 0

/******************************************************************
Purpose :   This stored procedure will populate data from the DataInBAFFEOIImport table
			to the CampusEOIImport66 table

Inputs  :	@iEmpID		Employers ID
			@iJobID		Job ID

Returns :   None

Authors :	Thuy Bui	Created		07/27/2005
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iErrNo	int
DECLARE @iAudiltID	int

DECLARE	@vcMsg	varchar(255)


/*
DECLARE	@iEmpID	int,
		@iJobId	int,
		@iDemo	int

SELECT	@iEmpID	= xxx,
		@iJobId	= xxx,
		@iDemo	= 0
*/


SET @iAudiltID = -99

SET @iDemo = ISNULL(@iDemo, 0)

-- Clean out old data
DELETE 
FROM	CampusEOIImport66
WHERE	mapJobsID = @iJobId

IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1
		
		GOTO ERRORHANDLER
	END


/************************************************************
		Insert the Data into  -- CampusEOIImport66 --
************************************************************/
INSERT	INTO CampusEOIImport66
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[EOIImportID],
		[CampusEOIImportID],
		[TaxPayerID],
		[Type],
		[LastName],
		[FirstName],
		[ProductName],
		[Status],
		[EffectiveDate],
		[TotalVolume],
		[StatusAction],
		[ClientID],
		[ProcessFlag],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag]
		)
		(
		SELECT DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				P.[RecordID],                                                  -- [EOIImportID]
				NULL,                                            				-- [CampusEOIImportID]
				P.[TaxpayerID],                                                   -- [TaxPayerID]
				P.[Type],                                                         -- [Type]
				P.[LastName],                                                     -- [LastName]
				P.[FirstName],                                                    -- [FirstName]
				P.[Product],                                                  -- [ProductName]
				P.[Status],                                                       -- [Status]
				P.[EffDate],                                                -- [EffectiveDate]
				P.[TotalVol],                                                  -- [TotalVolume]
				P.[StatusAction],                                                 -- [StatusAction]
				E.[EmployersID],                                                  -- [ClientID]
				0,                                                  				-- [ProcessFlag]
				GETDATE(),                                               			-- [DataChangeDate]
				@iAudiltID,                                                 		-- [AuditLogonID]
				NULL                                                   				-- [ChangeFlag]
		FROM 	DataInBAFFEOIImport	AS P 
				INNER JOIN camEmployers AS E on E.[EmployerKey] = CAST(@iEmpID AS varchar)
		WHERE	[mapJobsID] = @iJobId
		AND		[ErrorFlag] IS NULL
		)


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END
	

RETURN


ERRORHANDLER:
	SELECT @vcMsg =
		CASE @iErrNo
			WHEN 1 THEN 'Cannot TRUNCATE CampusEOIImport66 table.'
			
			WHEN 2 THEN 'Cannot INSERT records into CampusEOIImport66 table.'
			
			ELSE 'Encountered unknown error.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

